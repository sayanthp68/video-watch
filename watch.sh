#!/bin/bash
# Usage: watch.sh <url-or-local-file> [out_dir] [seconds_between_frames]
# Downloads a video, saves frames and a timestamped transcript.
set -euo pipefail

SRC="${1:?usage: watch.sh <url-or-file> [out_dir] [frame_every_seconds]}"
OUT="${2:-$PWD/video-watch-$(date +%Y%m%d-%H%M%S)}"
EVERY="${3:-}"
MODEL_NAME="${WHISPER_MODEL:-small}"   # tiny|base|small|medium; bigger = more accurate, slower, more memory
MODEL="$HOME/.cache/whisper-cpp/ggml-$MODEL_NAME.bin"

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)  # Windows (Git Bash, which Claude Code uses)
    # winget links and the whisper folder, so tools work without restarting Claude Code
    PATH="$PATH:$(cygpath -u "${LOCALAPPDATA:-}")/Microsoft/WinGet/Links:$HOME/.local/whisper-cpp"
    INSTALL="winget install yt-dlp.yt-dlp Gyan.FFmpeg; whisper-cli: unzip whisper-bin-x64.zip from https://github.com/ggml-org/whisper.cpp/releases/latest so whisper-cli.exe sits in ~/.local/whisper-cpp/" ;;
  *) INSTALL="brew install yt-dlp ffmpeg whisper-cpp" ;;
esac

for t in yt-dlp ffmpeg ffprobe whisper-cli; do
  command -v "$t" >/dev/null || { echo "missing $t: $INSTALL" >&2; exit 1; }
done

mkdir -p "$OUT/frames"

# 1. Video
if [ -f "$SRC" ]; then
  VIDEO="$SRC"
else
  yt-dlp -q --no-playlist -f 'bv*[height<=720]+ba/b[height<=720]/b' \
    --merge-output-format mp4 -o "$OUT/video.%(ext)s" --write-info-json "$SRC"
  VIDEO="$(ls "$OUT"/video.* | grep -v '\.json$' | head -1)"
fi

DUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$VIDEO" | cut -d. -f1)"
DUR="${DUR:-0}"

# 2. Frames: default aims for ~30 frames, never closer than 2 s apart
if [ -z "$EVERY" ]; then EVERY=$(( DUR / 30 )); [ "$EVERY" -lt 2 ] && EVERY=2; fi
ffmpeg -loglevel error -y -i "$VIDEO" -vf "fps=1/$EVERY,scale=640:-2" -q:v 4 "$OUT/frames/f_%04d.jpg"
# rename to the second each frame was taken at (fps filter takes frame N at (N-1)*EVERY s)
i=0; for f in "$OUT"/frames/f_*.jpg; do
  s=$(( i * EVERY )); mv "$f" "$OUT/frames/$(printf '%02d-%02d' $((s/60)) $((s%60))).jpg"; i=$((i+1))
done

# 3. Transcript (skipped if the video has no audio)
if ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$VIDEO" | grep -q .; then
  if [ ! -f "$MODEL" ]; then
    mkdir -p "$(dirname "$MODEL")"
    echo "downloading whisper model $MODEL_NAME (one time)..." >&2
    curl -fsSL -o "$MODEL.part" "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-$MODEL_NAME.bin"
    mv "$MODEL.part" "$MODEL"
  fi
  ffmpeg -loglevel error -y -i "$VIDEO" -ar 16000 -ac 1 -c:a pcm_s16le "$OUT/audio.wav"
  whisper-cli -m "$MODEL" -l "${WHISPER_LANG:-auto}" -t 4 -otxt -osrt -of "$OUT/transcript" -f "$OUT/audio.wav" >/dev/null 2>"$OUT/whisper.log"
  rm -f "$OUT/audio.wav"
else
  echo "(no audio track)" > "$OUT/transcript.txt"
fi

# 4. Delete the downloaded video (never a local file the user passed in)
if [ "$VIDEO" != "$SRC" ]; then rm -f "$VIDEO"; VIDEO="$SRC (downloaded copy deleted)"; fi

echo "video:      $VIDEO"
echo "duration:   ${DUR}s"
echo "frames:     $(ls "$OUT/frames" | wc -l | tr -d ' ') in $OUT/frames (one every ${EVERY}s, named mm-ss.jpg)"
echo "transcript: $OUT/transcript.srt (timestamped), $OUT/transcript.txt"

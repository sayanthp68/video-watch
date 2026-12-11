# video-watch

A [Claude Code](https://claude.com/claude-code) skill that watches a video for you.

Paste a link (YouTube, Instagram, X, or any site [yt-dlp](https://github.com/yt-dlp/yt-dlp) supports) or a local file, and Claude gives you:

- a one-line summary
- a timeline: what is shown and said at each moment
- the on-screen text
- the hook, structure and CTA, if it's a reel or an ad

It runs entirely on your laptop. Free, with no API key and no uploads.

## Install

Open Claude Code and paste:

```
Install the video-watch skill from https://github.com/sayanthp68/video-watch
```

Or do it yourself:

```bash
git clone https://github.com/sayanthp68/video-watch ~/.claude/skills/video-watch
brew install yt-dlp ffmpeg whisper-cpp   # Mac
```

**Mac:** needs [Homebrew](https://brew.sh).

**Windows:** Claude Code runs this through Git Bash (part of Git for Windows, which Claude Code already needs). Install the tools with:

```bash
winget install yt-dlp.yt-dlp Gyan.FFmpeg
```

Then download `whisper-bin-x64.zip` from the [whisper.cpp releases](https://github.com/ggml-org/whisper.cpp/releases/latest) and unzip it so `whisper-cli.exe` sits in `~/.local/whisper-cpp/`. Or just ask Claude to do it.

## Use

In Claude Code, paste a video link and say **"watch this video"**.

The first run downloads a speech model (~470 MB), so give it a few minutes.

## How it works

1. `yt-dlp` downloads the video (720p or lower).
2. `ffmpeg` takes about 30 screenshots spread across the video.
3. Whisper turns the audio into a timed transcript, on your machine.
4. The downloaded video is deleted, and Claude reads the screenshots and transcript together.

Private or login-only posts can't be downloaded. Give Claude the video file instead.

## License

MIT

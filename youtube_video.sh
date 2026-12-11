#!/bin/bash
yt-dlp --js-runtimes node --remote-components ejs:github \
  -f "bestvideo[height<=720]+bestaudio/best" \
  --remux-video mp4 "$1"

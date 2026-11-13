#!/bin/zsh
set -euo pipefail
here=${0:A:h:h}
mkdir -p "$here/.cache/clang"
export CLANG_MODULE_CACHE_PATH="$here/.cache/clang"
if [[ -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk ]]; then
  export SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
fi
sample_dir=$(mktemp -d /tmp/Clipbook-check-video.XXXXXX)
trap 'rm -rf "$sample_dir"' EXIT
if command -v ffmpeg >/dev/null 2>&1; then
  ffmpeg -hide_banner -loglevel error -f lavfi -i color=c=blue:size=320x180:rate=24 \
    -f lavfi -i sine=frequency=440 -t 4 -c:v mpeg4 -q:v 4 -c:a aac -shortest \
    -y "$sample_dir/source.mp4"
  export CLIPBOOK_CHECK_VIDEO="$sample_dir/source.mp4"
fi
swift run --disable-sandbox --package-path "$here" --scratch-path "$here/.build" ClipbookChecks

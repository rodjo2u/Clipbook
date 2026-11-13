#!/bin/zsh
set -euo pipefail
here=${0:A:h:h}
mkdir -p "$here/.cache/clang"
export CLANG_MODULE_CACHE_PATH="$here/.cache/clang"
if [[ -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk ]]; then
  export SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
fi
swift run --disable-sandbox --package-path "$here" --scratch-path "$here/.build" ClipbookChecks

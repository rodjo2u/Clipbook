#!/bin/zsh
# Builds Clipbook and packages it at Build/Clipbook.app.
#
# Usage: ./build.sh            debug build, package
#        ./build.sh --debug    debug build, install
#        ./build.sh --release  optimized build, when the toolchain supports dSYM generation
#        ./build.sh --open     install, then quit the running copy and open the new one
set -euo pipefail
here=${0:A:h}
name="Clipbook"
scratch="$here/.build"
mkdir -p "$here/.cache/clang"
export CLANG_MODULE_CACHE_PATH="$here/.cache/clang"
if [[ -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk ]]; then
  export SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
fi
config=debug
[[ " $* " == *" --release "* ]] && config=release

# Sign with your Apple Development certificate when you have one (Xcode >
# Settings > Accounts). Otherwise sign ad hoc, which is fine for your own Mac.
identity="${SIGN_IDENTITY:-}"
if [[ -z "$identity" ]]; then
  identity=$(security find-identity -v -p codesigning 2>/dev/null | grep -m1 -o '"Apple Development: [^"]*"' | tr -d '"' || true)
fi
[[ -n "$identity" ]] || identity=-

build_log=$(mktemp)
build_ok=1
swift build --disable-sandbox -c "$config" --package-path "$here" --scratch-path "$scratch" > "$build_log" 2>&1 || build_ok=0
grep -E "error|warning|Build complete" "$build_log" | grep -v "^\[" || true
rm -f "$build_log"
[[ "$build_ok" == 1 ]] || { echo "build failed"; exit 1; }
bin="$scratch/$config/$name"
[[ -x "$bin" ]] || { echo "build failed"; exit 1; }
# swift build can report success while an edited file failed to compile. Catch that.
stale=$(find "$here/Sources/Clipbook" "$here/Sources/ClipbookKit" -name '*.swift' -newer "$bin" | head -1)
if [[ -n "$stale" ]]; then
  echo "build failed: binary is older than $stale"
  swift build --disable-sandbox -c $config --package-path "$here" --scratch-path "$scratch" 2>&1 | grep -E "error" | head -20
  exit 1
fi

app="$here/Build/$name.app"
mkdir -p "$here/Build"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/$name"
sed -e "s/__BUILD__/$(date +%Y%m%d%H%M)/" "$here/Info.plist.in" > "$app/Contents/Info.plist"
# The layered icon uses actool when available, with an icns fallback otherwise.
if [[ -d "$here/Icon/AppIcon.icon" ]]; then
  car="$here/Resources/Assets.car"
  icns="$here/Resources/AppIcon.icns"
  if [[ ! -f "$icns" || -n "$(find "$here/Icon/AppIcon.icon" "$here/tools/make_fallback_icon.swift" -newer "$icns" | head -1)" ]] \
    || { xcrun --find actool >/dev/null 2>&1 && [[ ! -f "$car" ]]; }; then
    "$here/tools/make_icon.sh"
  fi
  cp -X "$icns" "$app/Contents/Resources/"
  if [[ -f "$car" ]]; then cp -X "$car" "$app/Contents/Resources/"; fi
fi
xattr -cr "$app" 2>/dev/null || true
codesign --force --sign "$identity" "$app" 2>&1 | grep -v "replacing existing signature" || true
echo "installed $app (signed: ${identity})"

if [[ " $* " == *" --open "* ]]; then
  osascript -e "quit app \"$name\"" 2>/dev/null || true
  sleep 0.5
  open "$app"
fi

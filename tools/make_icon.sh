#!/bin/zsh
# Compiles Icon/AppIcon.icon with actool when available, or renders a standard
# AppIcon.icns fallback from the same geometry without Xcode.
#   Resources/Assets.car     Liquid Glass looks (actool only)
#   Resources/AppIcon.icns   Finder, Dock, and non-Xcode fallback
# build.sh runs this when the .icon changed. Run it by hand to check errors.
set -euo pipefail
here=${0:A:h}
repo=${here:h}
icon="$repo/Icon/AppIcon.icon"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$repo/Resources"

# actool fails on a missing layer image, so it doubles as the validator.
# The .icon must be named AppIcon.icon to match --app-icon, or actool
# writes nothing and still exits 0. Check the output to catch that.
if xcrun --find actool >/dev/null 2>&1; then
  xcrun actool "$icon" --compile "$work" --platform macosx \
    --minimum-deployment-target 26.0 --app-icon AppIcon \
    --output-partial-info-plist "$work/partial.plist" \
    --output-format human-readable-text --errors --warnings >"$work/log" 2>&1 || { cat "$work/log"; exit 1; }
  [[ -f "$work/Assets.car" && -f "$work/AppIcon.icns" ]] || { cat "$work/log"; echo "actool wrote no icon"; exit 1; }
  cp "$work/Assets.car" "$work/AppIcon.icns" "$repo/Resources/"
  echo "wrote Resources/Assets.car and Resources/AppIcon.icns"
else
  mkdir -p "$repo/.cache/clang"
  export CLANG_MODULE_CACHE_PATH="$repo/.cache/clang"
  if [[ -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk ]]; then
    export SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
  fi
  swift "$repo/tools/make_fallback_icon.swift" "$work/AppIcon.iconset" "$repo/Resources/AppIcon-preview.png"
  python3 "$repo/tools/pack_icns.py" "$work/AppIcon.iconset" "$repo/Resources/AppIcon.icns"
  rm -f "$repo/Resources/Assets.car"
  echo "wrote Resources/AppIcon.icns and AppIcon-preview.png (Icon Composer tools unavailable)"
fi

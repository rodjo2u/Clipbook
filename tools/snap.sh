#!/bin/zsh
# Snapshots of every page in light and dark, with seed data, on a fresh test store.
# Usage: tools/snap.sh            all pages
#        APP_SNAPSHOT_PAGES=videos,settings tools/snap.sh
#        tools/snap.sh -AppleShowScrollBars Always     see the scroll bars as people with a mouse see them
set -u
app="${0:A:h:h}/Build/Clipbook.app/Contents/MacOS/Clipbook"
store=/tmp/Clipbook-test.store
shots=/tmp/Clipbook-shots
# A crashed run leaves saved window state, and the next launch would wait on a "reopen windows?" alert.
# Seed data only fills an empty store, so start from nothing.
rm -f $store $store-shm $store-wal
rm -rf $shots
sample_dir=/tmp/Clipbook-sample-videos
mkdir -p "$sample_dir"
if command -v ffmpeg >/dev/null 2>&1; then
  ffmpeg -hide_banner -loglevel error -f lavfi -i testsrc=size=640x360:rate=24 -t 12 -pix_fmt yuv420p -c:v mpeg4 -y "$sample_dir/Designing a Better Workflow.mp4"
  cp "$sample_dir/Designing a Better Workflow.mp4" "$sample_dir/SwiftUI Conference Session.mp4"
  cp "$sample_dir/Designing a Better Workflow.mp4" "$sample_dir/Coffee Brewing Tutorial.mp4"
fi
APP_STORE=$store APP_SEED=1 APP_SNAPSHOT=$shots $app "$@"

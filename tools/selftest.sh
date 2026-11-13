#!/bin/zsh
# Runs the in-app self-test against a fresh store in /tmp. Exit code 0 when every check passed.
set -u
rm -rf ~/Library/Saved\ Application\ State/com.ipetkovski.clipbook.savedState
store=/tmp/Clipbook-self.store
rm -f $store $store-shm $store-wal
APP_STORE=$store ~/Applications/Clipbook.app/Contents/MacOS/Clipbook --selftest

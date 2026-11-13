#!/bin/zsh
# Runs the in-app self-test against a fresh store in /tmp. Exit code 0 when every check passed.
set -u
store=/tmp/Clipbook-self.store
rm -f $store $store-shm $store-wal
APP_STORE=$store "${0:A:h:h}/Build/Clipbook.app/Contents/MacOS/Clipbook" --selftest

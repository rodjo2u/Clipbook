# Clipbook

Clipbook is a native macOS 26 app for saving named moments from videos and tracking which ones you have mastered.

## Open the app

Run `./build.sh`, then open `Build/Clipbook.app` in Finder. The build script uses the locally installed Command Line Tools and signs the app for local use. The icon is included as a standard `.icns`; Xcode's `actool` can also compile its layered Liquid Glass source. `./build.sh --release` requests an optimized build when the local toolchain supports it.

## Use it

1. Choose **Library Folder…** from the Videos toolbar or General Settings. Clipbook scans that folder and its subfolders for `.mp4`, `.mov`, and `.m4v` files.
2. Select a video and use the native player to seek to a useful moment.
   Use the **Speed** menu below the player to slow playback to 0.25×, 0.5×, or 0.75×; the same control is available when reviewing a clip.
3. Click **Set Start**, seek to the end, and click **Set End**. Name the range and click **Save Clip**. You can also edit the timestamps as `mm:ss` or `hh:mm:ss`; while editing a time, press ↑ or ↓ to move it one second.
4. Open **Clips** to review saved ranges. The clip player starts at `00:00` and ends after the saved range's length, while the original Start and End timestamps remain visible below it. **Go to Video** opens the full source video at the clip's Start time. Use **Mark Done** when you have mastered it; you can return it to **In Progress**.

The search field above each list filters as you type. Both fields match phrases in video and clip titles: a clip name can find its source in Videos, and a video name can find its saved moments in Clips.

Clipbook stores clip names, timestamps, source paths, and status in `~/Library/Application Support/Clipbook/clips.json`. Videos stay in your chosen folder. A clip uses an in-memory playback timeline that references the original file; no copied or edited video file is created. If a source video moves, move it back to its saved path to restore playback.

## Development checks

- `./build.sh --debug` builds the app bundle.
- `tools/check-core.sh` checks timecodes, recursive scanning, range validation, and persistence without starting the GUI.
- `tools/grid-lint.sh` checks spacing values.
- `tools/selftest.sh` and `tools/snap.sh` run GUI checks on a Mac session that can launch apps and capture windows.

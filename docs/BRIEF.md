# Clipbook

Clipbook is a personal Mac app for finding, saving, and revisiting useful moments in a video library.

## Replaces
Scrubbing through videos again and keeping timestamps in separate notes.

## Main jobs
1. Choose a folder and browse its videos.
2. Play a video and save an interesting range with a name.
3. Revisit saved clips and mark mastered clips Done.

## Data
- Library: selected folder bookmark.
- Video: file URL and display name, discovered from the selected folder.
- Clip: stable ID, video path, name, start and end seconds, Done status, creation date.

## Shape
One sidebar window with Videos and Clips pages, macOS 26 or later. Local data, offline, no account.

## System hooks
Folder picker and persisted security scoped bookmark. Video playback through AVKit.

## Reference
None.

## Look
Native Mac controls with the system accent color. Keep the video and saved moments prominent.

## Not in version one
- Video editing or exporting media files.
- Cloud sync or sharing.
- Automatic transcription, tagging, or AI suggestions.

## Design plan
- Archetype: sidebar window with a video list and playback detail; Clips is a saved reference list.
- Information architecture: Videos, Clips, Settings.
- Commands: Choose Library Folder… (Shift-Command-O); Refresh Library (Command-R); save a clip from the inline editor; mark Done from the clip row; rename videos and clips from their row context menus.
- Empty states: choose a folder for Videos; save a range for Clips.
- Feeling: calm and precise.

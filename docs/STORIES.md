# Stories

## M1 Core loop

### S-001 Choose a library folder
As the user, I choose the folder holding my videos and see its playable files.
Screens: videos-empty, videos-library
Acceptance:
- [manual] Choose a folder and see supported video files in it and its subfolders.
- [manual] Quit and reopen; the folder remains selected and videos reappear.
UX:
- Flow: Choose Library Folder… -> pick a folder -> video list appears; Cancel leaves the current library in place.
- Surface: system folder picker from the empty state, toolbar, or Settings.
- States: empty "Choose a Library Folder"; inaccessible folder offers "Choose Library Folder…".
- Words: "Library Folder", "Choose Library Folder…", "Refresh Library".
- Access: folder controls have text labels and work from the keyboard.
Status: doing

### S-002 Play a video
As the user, I select a video and play, pause, and seek through it.
Screens: videos-library
Depends: S-001
Acceptance:
- [manual] Selecting a video shows its name and an AVKit player with playback controls.
- [manual] Seeking changes the current time used by timestamp capture.
UX:
- Flow: select a video -> play or seek -> current time updates.
- Surface: video detail beside the library list.
- States: empty selection explains how to start; unsupported files are omitted from the list.
- Words: "Select a Video", "Current Time".
- Access: native player controls support keyboard and accessibility.
Status: doing

### S-003 Save a named clip
As the user, I capture Start and End from playback, name the range, and save it.
Screens: videos-library, clips-library
Depends: S-002
Acceptance:
- [manual] Set Start and End from the current playback position and save a nonempty name.
- [manual] Pressing ↑ or ↓ while editing Start or End changes it by one second, stopping at zero or the video duration.
- [manual] End must be later than Start and no later than video duration.
- [manual] The saved clip survives an app restart and appears under its video and in Clips.
UX:
- Flow: seek -> Set Start -> seek -> Set End -> name clip -> Save Clip; editing fields remains possible before save.
- Surface: inline editor below the player, so the video remains visible.
- States: invalid range or missing name shows a specific inline message; save clears the editor.
- Words: "Set Start", "Set End", "Save Clip", "Clip Name".
- Access: labeled time fields; ↑ and ↓ adjust one second; buttons work from the keyboard.
Status: doing

### S-004 Review saved clips
As the user, I browse saved clips and jump to their video at the marked start.
Screens: clips-library
Depends: S-003
Acceptance:
- [manual] Clips lists names, source video, range, and status.
- [manual] Selecting a clip opens its source video at the saved start.
- [manual] The clip player shows a timeline from 00:00 to the range length without creating a media copy.
- [manual] Go to Video selects the source in Videos and seeks to the saved Start time.
UX:
- Flow: Clips -> select a clip -> source video opens at Start.
- Surface: sidebar Clips page with a selectable list and playback detail.
- States: empty "No Clips Yet" with guidance to save a clip; unavailable source explains how to restore access.
- Words: "Clips", "Open Clip".
- Access: status is readable as text, not color alone.
Status: doing

### S-005 Mark a clip Done
As the user, I mark a mastered clip Done and can return it to In progress.
Screens: clips-library, videos-library
Depends: S-003
Acceptance:
- [manual] Status changes immediately in both clip lists and survives restart.
- [manual] A Done clip can be returned to In progress.
UX:
- Flow: clip row -> Mark Done -> Done appears; click again to return to In progress.
- Surface: inline row control and menu action.
- States: both statuses have text and an SF Symbol.
- Words: "Mark Done", "Mark In Progress".
- Access: control label describes its action and current state.
Status: doing

### S-006 Search video and clip titles
As the user, I filter either list by a phrase in a video or clip title.
Screens: videos-library, clips-library
Depends: S-001, S-003
Acceptance:
- [manual] Each list has a search field directly above it and filters as I type.
- [manual] A clip title can find its source video, and a video title can find its clips.
- [manual] The Videos and Clips search terms remain separate when switching pages.
- [manual] An unmatched phrase shows a clear no-results message without hiding the search field.
- [unit] Search ignores case and outer whitespace but requires the phrase to appear in order.
UX:
- Flow: type in the search field -> matching rows remain -> clear the field to show all rows.
- Surface: native search field above each list.
- States: "No Matching Videos" and "No Matching Clips" suggest a different phrase; an empty library keeps its setup message.
- Words: "Search Videos", "Search Clips".
- Access: both search fields have visible prompts and accessibility labels; the native clear button removes the phrase.
Status: doing

### S-007 Rename videos and clips
As the user, I rename a video or saved clip from its right-click menu.
Screens: videos-library, clips-library
Depends: S-001, S-003
Acceptance:
- [manual] Right-clicking a video offers Rename Video…; saving changes the file name and keeps its extension.
- [self-test] Renaming a video updates its selected path and every saved clip path that refers to it.
- [manual] Right-clicking a clip offers Rename Clip and focuses its inline name field.
- [manual] Return saves either name and Escape cancels; empty names and conflicting video names are rejected.
UX:
- Flow: right-click a video -> Rename Video… -> edit its base name -> Rename updates the video and linked clips; or right-click a clip -> Rename Clip -> edit inline -> Return saves; Escape cancels either edit.
- Surface: a short sheet for the source file name; inline field for a clip name already shown in its row.
- States: preserve the video extension; show file-system errors in the rename sheet; trim names and reject empty clip names.
- Words: “Rename Video…”, “Rename Clip”, “Video name”, “Clip name”, “File extension”.
- Access: Return confirms, Escape cancels, and the focused video-name field is ready for typing.
Status: doing

## Later
- Export clip references.
- Quick keyboard capture while playing.

## Dropped
- Accounts, sharing, sync servers, billing, and analytics.

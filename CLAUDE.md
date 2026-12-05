# Clipbook

A native macOS app in SwiftUI. It keeps clip metadata in a local JSON file
and reads videos from a folder chosen by the user. It needs no server.

## Layout

- `Sources/Clipbook/` the app. `App.swift` has the window and menus; `Models.swift` has UI state.
- `Sources/ClipbookKit/` data, timecode, scan, and validation logic with no SwiftUI.
- `Sources/ClipbookChecks/` headless checks for the core logic.
- `Package.swift` a Swift package. There is no Xcode project.
- `build.sh` builds and signs `Build/Clipbook.app`.
- `Icon/AppIcon.icon` is an Icon Composer source. `build.sh` compiles it when `actool` is installed.
- `docs/` the brief, the screen index, and the user stories, when they exist.

## Build and check

- Build and package: `./build.sh`.
- Run both test suites for every code change: `tools/check-core.sh` and `tools/selftest.sh`. Run `tools/selftest.sh` directly; it works without elevated access and uses the app's real functions with a /tmp store. Add a check for every story with logic in `SelfTest.swift`.
- After every UI change, take snapshots with sample data and look at them: `tools/snap.sh`.
  It writes `/tmp/Clipbook-shots/<page>-light.png` and `-dark.png` for every sidebar page, and `settings-<tab>-light.png` and `-dark.png` for every Settings tab, then quits. `APP_SNAPSHOT_PAGES=videos,settings tools/snap.sh` limits the pages.
  For a panel, sheet, or popover, add a capture to `Snapshot.swift` like the Settings loop.
- Snapshots, seed data, and the self-test use an `APP_STORE` test file in /tmp.
- Never test against real clip data in `~/Library/Application Support/Clipbook/`.
- Then check the grid: `tools/grid-lint.sh` and `swift tools/check-layout.swift /tmp/Clipbook-shots/*-layout.json`. Both print PASS.
- A change is done when the build has no errors, the grid checks pass, and you looked at the light and dark snapshots.
- After the build, tests, and any required snapshot checks pass, run `./build.sh --open` to rebuild, install, and restart Clipbook with the latest changes before committing and pushing.

## Design rules

- Use Apple's controls and system styles. Only the accent color is custom: `UI/Theme.swift` (`ThemeStore.defaultID`). People change it, and light or dark mode, in Settings > Appearance.
- Views use `.tint`, `Palette.accent`, `Palette.accentText` (accent-colored text), and `Palette.onAccent` (text on an accent fill). Never hard-code colors, radii, or durations in views.
- Compare accents: add `APP_ACCENT=<id>` to the snapshot command.
- Spacing comes from `Space` in `UI/Grid.swift`, on a 4 pt grid. Mark custom pages and cards with `.gridArea` and `.gridProbe`.
- Windows open calm: `.noInitialFocus()` on every window and sheet (no focus ring or selected text on open), `.fitsContent()` on sheets and Settings tabs (no scroll bar with nothing to scroll). System scroll bars. Both in `UI/WindowBehavior.swift`.
- Settings: one tab per topic in `SettingsView.swift`, one grouped Form per tab. Add a case to `SettingsTab` for a new tab.
- Window chrome (title bar, toolbar, sidebar, menus, sheets) stays system. Buttons use system styles, like `.borderedProminent`.
- Colors: `.primary`, `.secondary`, `.tint`, and system colors. Never fixed grays or white for text.
- Every action has a menu bar item and a keyboard shortcut.
- `Label` for icon and text pairs. SF Symbols for icons.
- `ContentUnavailableView` for empty states.
- Liquid Glass belongs to floating controls only, never to content.

## Skills

The bama plugin has a skill for each step: `mac-design` (design rules),
`design-system` (accent and tokens), `layout-grid`, `ux-design`,
`swift-swiftui`, `os-integrations`, `performance`, `build-and-verify`,
`test-mac-app`, `app-icon`, `user-stories`, and `improve-loop`. Use them.

## Git

- The user has authorized routine Git operations. Stage and commit each completed change, then push it to `origin/main` without asking again in chat.
- Use SSH for the GitHub remote when configured. Reuse existing command approvals for `git add`, `git commit`, and `git push`; don't request elevated access for the self-test or other commands that run in the sandbox.
- Commit messages should say what the user can now do.

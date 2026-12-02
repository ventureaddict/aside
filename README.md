# Aside

A personal, local macOS screenshot notebook. Capture the thing you noticed, add the thought while it is fresh, and return to it when you have time.

## Run

Requires macOS 14 or newer and the Swift 6 toolchain (Xcode).

```sh
./script/build_and_run.sh
```

The Codex Run action runs the same script. The built app is `dist/Aside.app`; the build script reuses a single existing Apple Development identity when available. Set `ASIDE_SIGNING_IDENTITY` explicitly if you have multiple identities. Without one, it falls back to ad-hoc signing with a warning that screen access may need reauthorizing after rebuilds. No signing identities are created or modified. Aside stays running in both the menu bar and Dock. Click its geometric icon in the top-right menu bar and choose Open shelf. Closing the Shelf does not quit Aside; the menu item and clicking the Dock icon both reopen it. Quit from the Aside menu or press Command-Q while Aside is active.

## Workflow

- **Shift-Command-2**: select a screen region, then annotate it. Aside requests Screen Recording permission before hiding the Shelf. If access is missing, an inline notice opens the correct System Settings pane and offers retry, safe relaunch, or import. Enable Aside there and relaunch if macOS requests it. Escape cancels selection after access is granted.
- **Shift-Command-1**: annotate the latest image in your screenshot folder. Settings lets you choose the folder. The default is the macOS screenshot location, falling back to Desktop. This chooses the most recently modified supported image, regardless of filename. Reusing the same image reopens its existing thought.
- **Command-I**, Import, or drag an image file into the library: add an existing screenshot.
- The screenshot opens in a separate floating capture panel. Type in the focused annotation field, or use your usual Wispr Flow shortcut. **Command-Return** saves and returns you to the previous app. **Escape** or **Command-W** keeps the unfinished thought for later and dismisses the panel. A brief confirmation offers Edit. No title is required. A failed save leaves the panel and thought intact.
- Browse larger screenshots and full annotations in the frosted Shelf. Search titles, annotations, and source app names. Click a card to edit, or right-click for copy, export, and archive actions. Restore archived captures from Archive.
- Copy the screenshot or annotation separately. Copy image + context places PNG and text representations on the clipboard. The receiving app chooses which representation it accepts; it may paste only one.
- Export bundle creates a new folder containing `screenshot.png` and `context.md`. Attach the image and paste the Markdown into Claude or another coding agent. Aside does not automatically send messages.

## Storage

On first launch, Aside copies an existing Unfiltered library into its new location, preserving the original.

All screenshots and `library.json` live in `~/Library/Application Support/Aside/`. The app makes no network requests. Back up this folder to retain your library. An unreadable index is reported without being overwritten. Files are written atomically. There is no automatic ingestion of your screenshot folder.

## Verify

```sh
swift test
./script/build_and_run.sh --verify
```

Tests cover persistence and exports plus real AppKit lifecycle integration: menu-item dispatch, icon rasterization, hide/close/reopen, keyboard save, repeated capture cycles, cancellation, and capture failure. Screenshot selection is injected in automated tests, so no OS screen permission is required by the test suite. Build script also accepts `--debug`, `--logs`, and `--telemetry`.

## CI

GitHub Actions runs the macOS build and full test suite on pull requests and pushes to `main`. The workflow pins Xcode 16.4, treats compiler warnings as errors, checks shell syntax, and builds and validates an ad-hoc-signed app bundle. It can also be started manually from the Actions tab. Tests use injected screenshot capture and do not need Screen Recording permission.

To build a bundle without stopping or launching Aside:

```sh
ASIDE_SIGNING_IDENTITY=- ASIDE_DIST_DIR=/tmp/aside-ci ./script/build_and_run.sh --build-only
```

`ASIDE_DIST_DIR` overrides the output folder; it defaults to `dist`. CI uses a temporary folder and needs no signing certificates or secrets.

## Icon

An original three-part open-corner mark inspired by the supplied reference's monochrome geometric style. Source: `Assets/AsideMark.svg`. The application and menu bar use the same geometry. Rebuild PNG and ICNS assets after changing `script/generate_icon.swift`:

```sh
swift script/generate_icon.swift Assets/Aside.iconset
iconutil -c icns Assets/Aside.iconset -o Assets/Aside.icns
```

## Current limits

No cloud, background folder watching, OCR, or direct agent integration. Shortcut combinations are currently fixed; conflicts are reported at launch. Live Wispr dictation and paste behavior in third-party chat apps require testing in those apps. Only one capture editor opens at a time, so another shortcut focuses the existing thought instead of replacing it.

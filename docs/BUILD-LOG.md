# First build, November 23, 2026

Scope: separate Unfiltered project, not an Obvious Desktop change. The supplied work-order screenshots are example capture content.

Implemented: native SwiftUI library and menu bar app, Carbon global shortcuts, interactive region capture, latest screenshot import, file import/drop, image deduplication for latest-screenshot annotation, editable notes, search, reversible archive, clipboard actions, portable exports, local atomic persistence, custom geometric icon, and Codex Run action.

Verification: Swift build passed. Four XCTest cases passed for persistence, corrupt-index protection, export contents/collision protection, and failed export cleanup. App bundle launched and process verification passed. Native UI checks confirmed import of the supplied first example, focused annotation entry, save, search/clear, archive, restart persistence, archive navigation, and restore. UI testing caught and fixed sidebar selection handling.

Live region capture, OS permission granting, global hotkeys in other apps, and Wispr Flow dictation still need user-environment verification. Clipboard multi-format behavior varies by receiving app; export is the reliable complete handoff.

Renamed the app and modules to Aside after Jon selected the name. Added a non-destructive first-launch copy of the old Unfiltered library into Aside.

## Shelf and quick capture implementation

Replaced the initial sidebar/list with the approved spacious Shelf, uncropped previews, full annotations, hover lift, pill controls, and native behind-window frosted materials. Annotation now uses a separate nonactivating key panel. Command-Return saves; Escape/Command-W keep the draft; both return to the originating app. Added a passive three-second confirmation with Edit and a quit-time draft save guard. No external sending, microphone recording, or storage migration changes.

Six XCTest cases pass, including draft completion and failed-save preservation. Native app launch/process check passed. Live visual/focus inspection was attempted but the computer-use runtime repeatedly expired; native visual matching, actual Wispr insertion, and real screen-permission behavior remain unverified.

## Menu bar lifecycle follow-up

User reported that capture made the app disappear and the menu bar entry was missing or unresponsive. PR #1 was verified merged; this work starts from current main. Startup, status-item ownership, and Shelf/settings windows are now managed by persistent AppKit controllers. The geometric menu image is explicitly rasterized as a template image; its menu always includes Open shelf. Dock reopen also shows the retained Shelf. Screenshot cancellation/failure restore the previously visible windows. Capture panel keyboard close/save are handled by native key equivalents.

Expanded native integration coverage is recorded in docs/QA.md. Live UI inspection remains limited by the inspector connection, independently of the passing AppKit tests.

Final QA: 12 tests pass, including six native AppKit integration cases. The fixed bundle builds and launches. The Run script now asks Aside to quit safely instead of using pkill. Live inspector inventory sees Aside running; attaching still expires, so physical menu bar placement and real Wispr/Screen Recording interaction remain explicitly unverified.

## Screen-access error follow-up

The supplied screenshot showed a generic blocking screen-access error. PR #2 was confirmed merged before this branch. Aside now requests permission in its own process before hiding windows, separates permission recovery from operational errors, and offers Settings, retry, safe relaunch, and import actions. The system capture result can explicitly indicate permission recovery. Development signing now reuses the existing Apple Development certificate instead of generating a new ad-hoc identity on each build. No certificates, credential settings, or TCC records were created, reset, or modified.

All 15 tests pass. The development-signed bundle launched; codesign verification with system-keychain access reports valid on disk and satisfies its certificate-based designated requirement. Live permission consent was not auto-granted or claimed verified.

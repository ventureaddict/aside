# First build, November 23, 2026

Scope: separate Unfiltered project, not an Obvious Desktop change. The supplied work-order screenshots are example capture content.

Implemented: native SwiftUI library and menu bar app, Carbon global shortcuts, interactive region capture, latest screenshot import, file import/drop, image deduplication for latest-screenshot annotation, editable notes, search, reversible archive, clipboard actions, portable exports, local atomic persistence, custom geometric icon, and Codex Run action.

Verification: Swift build passed. Four XCTest cases passed for persistence, corrupt-index protection, export contents/collision protection, and failed export cleanup. App bundle launched and process verification passed. Native UI checks confirmed import of the supplied first example, focused annotation entry, save, search/clear, archive, restart persistence, archive navigation, and restore. UI testing caught and fixed sidebar selection handling.

Live region capture, OS permission granting, global hotkeys in other apps, and Wispr Flow dictation still need user-environment verification. Clipboard multi-format behavior varies by receiving app; export is the reliable complete handoff.

Renamed the app and modules to Aside after Jon selected the name. Added a non-destructive first-launch copy of the old Unfiltered library into Aside.

## Shelf and quick capture implementation

Replaced the initial sidebar/list with the approved spacious Shelf, uncropped previews, full annotations, hover lift, pill controls, and native behind-window frosted materials. Annotation now uses a separate nonactivating key panel. Command-Return saves; Escape/Command-W keep the draft; both return to the originating app. Added a passive three-second confirmation with Edit and a quit-time draft save guard. No external sending, microphone recording, or storage migration changes.

Six XCTest cases pass, including draft completion and failed-save preservation. Native app launch/process check passed. Live visual/focus inspection was attempted but the computer-use runtime repeatedly expired; native visual matching, actual Wispr insertion, and real screen-permission behavior remain unverified.

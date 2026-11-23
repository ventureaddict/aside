# First build, November 23, 2026

Scope: separate Unfiltered project, not an Obvious Desktop change. The supplied work-order screenshots are example capture content.

Implemented: native SwiftUI library and menu bar app, Carbon global shortcuts, interactive region capture, latest screenshot import, file import/drop, image deduplication for latest-screenshot annotation, editable notes, search, reversible archive, clipboard actions, portable exports, local atomic persistence, custom geometric icon, and Codex Run action.

Verification: Swift build passed. Four XCTest cases passed for persistence, corrupt-index protection, export contents/collision protection, and failed export cleanup. App bundle launched and process verification passed. Native UI checks confirmed import of the supplied first example, focused annotation entry, save, search/clear, archive, restart persistence, archive navigation, and restore. UI testing caught and fixed sidebar selection handling.

Live region capture, OS permission granting, global hotkeys in other apps, and Wispr Flow dictation still need user-environment verification. Clipboard multi-format behavior varies by receiving app; export is the reliable complete handoff.

Renamed the app and modules to Aside after Jon selected the name. Added a non-destructive first-launch copy of the old Unfiltered library into Aside.

# Menu bar and capture QA

Follow-up to the disappearance/menu report after PR #1.

## Automated native integration

Run `swift test` on macOS with a WindowServer session. The tests use real NSStatusItem, NSMenu dispatch, NSWindow visibility/reopening, and capture panels. Screenshot selection is replaced by deterministic capture results, while image ingestion and disk persistence run normally. All data lives in temporary test libraries.

Covered: menu icon contains visible pixels and is a template; menu opens the same Shelf after orderOut and after close; menu survives both; Command-Return persists and dismisses; native window-close preserves an unfinished thought; two capture/save/menu-reopen cycles succeed; cancellation restores the Shelf and permits retry; failed screen access restores the Shelf and presents the error.

## Live checks still required

- Physical menu bar placement, including a crowded/notched display. macOS can hide items when menu bar space runs out; Clicking the Dock icon is a recovery path. Command-O also opens the Shelf while Aside is active.
- Actual region selection and permission prompts, with both save and Escape cancellation.
- Wispr insertion, focus return to the originating app, and multi-monitor/Space behavior.

The live inspector successfully listed Aside as running but repeatedly expired when attaching to its native UI. No claim of live mouse/keyboard verification is made.

The Run script now requests graceful termination and refuses to rebuild over an app that cannot quit safely. It no longer force-kills an active thought. Quit is declined during region selection.

# Aside design

Approved through the Shelf and quick-capture HTML prototypes on November 23, 2026.

The Shelf is a spacious, adaptive two-column screenshot notebook, becoming one column in narrower windows. Images retain their proportions and annotations remain fully visible. Cards have 28-point continuous corners, soft surface separation, and a subtle hover lift. Controls are pills. There are no decorative strokes, permanent navigation sidebar, or oversized headings.

Native behind-window NSVisualEffectView materials provide frosted glass in a transparent 34-point rounded Shelf and 32-point capture panel. System appearance and accessibility settings govern materials and text. Reduced motion removes hover movement.

Quick capture opens a separate 460-point nonactivating key panel with the screenshot attached, one focused native text editor, and no title requirement. Wispr Flow works through its regular text insertion. Command-Return saves and dismisses; Escape and Command-W persist the unfinished thought and dismiss. A passive confirmation offers Edit for three seconds. The previously active app is restored, without opening the Shelf. Failed persistence keeps the editor and draft available.

The underlying screenshot is saved before annotation begins. Existing titles are preserved; untitled captures derive a display/export heading from the first line of the thought. No cloud or microphone integration is added.

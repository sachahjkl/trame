# Editor wrapping

The multiline editor keeps the visual lines of its last text, with the text bytes that produced them.
Pointer input needs these lines before an edit. Keyboard navigation and drawing need the lines of the current text.
Use the same cache at each point, so moving a caret or building an unchanged editor does not wrap it again.

A hard newline separates paragraphs that wrap independently. Reuse complete paragraphs in the common prefix and suffix.
Wrap the changed paragraphs from their start with the regular line breaker.
A soft wrap is not a safe boundary: a change can move the following break or change the shaping of the line.
Shift the suffix line offsets and paragraph numbers when the middle changes length.

The buffer is public and some clients write to it directly. Compare exact bytes instead of relying on an edit notification.
This also covers committed IME text, paste, undo and accessibility edits.
Discard the layout when the effective wrap width, font state, font generation, face or size changes.
Keep the frame's draw data separate: an edit after the widget builds must not change that frame.

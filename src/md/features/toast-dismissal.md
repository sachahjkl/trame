# Toast dismissal

A toast has two targets. The corner button dismisses it without running the action.
The rest of the toast keeps its original click behavior.

The two targets share the toast's position and fade. The button occupies a reserved left gutter so it cannot cover the title or the wrapped message.
When the area is narrow, the side margin and decorations shrink to keep the button inside the toast and leave room for text.
The button's key is `###toast_close` directly under the toast's serial key.
The toast uses its current text layout for its height before the stack places it.
If the text needs more room than the minimum height, the corner still has its final position on the first frame.
This matters at the bottom and middle anchors, where a change of height moves the top edge.

The button uses the standard focusable button and the toolkit's translated “Dismiss” label.
Its accessible node is a sibling of the live region.
This keeps the title and message announcement intact and gives assistive technology a separate action.
The label has no hover tooltip because a tooltip can cover the message.

Both targets dismiss the same toast. Only the body can queue its callback. Its timer also ends a temporary toast, even if the dismiss button has focus.

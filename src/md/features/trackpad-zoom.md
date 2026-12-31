# Trackpad zoom

Pinching changes the visible part of a document. The point under the pointer stays in place.
The window, controls and saved interface scale stay unchanged. Keep ordinary two-finger scrolling and keyboard zoom independent.

Use the pointer position in client pixels and a positive scale ratio since the previous sample.
Carry that ratio in `Event.pinch_scale` on a finger scroll with zero wheel delta.
Zero means an ordinary scroll. Ignore unsupported pinches instead of resizing the interface.
Never infer a pinch from the Control modifier alone. Reset cumulative device state on cancellation.

Multiply samples for the same preview within a frame. Accept only positive, finite ratios and products in `f32`.
If a sample fails this check, keep the previous product and its pointer position. Later pointer motion must not move that anchor.

On Windows, keep system gesture recognition and handle only the resulting wheel stream.
Window registration alone does not affect `GetCurrentInputMessageSource`. Temporarily register the
thread around that query and balance each successful registration. This leaves other windows on the
thread unchanged. Without touchpad attribution, preserve ordinary wheel handling.
Treat a vertical touchpad wheel with `MK_CONTROL` as a pinch only if neither Ctrl key nor AltGr
is down. This is a heuristic: Windows supplies wheel units, not contact distances.

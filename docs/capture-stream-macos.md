# Screen capture streams on macOS

On macOS 13 or later, `capture.stream_open` uses ScreenCaptureKit for a selected display, window, or region.

1. Let the user select a source and ask to start the recording.
2. On the capture worker, call `capture.open`, then `capture.stream_open` with that source.
3. Call `capture.stream_next` on the same worker. If it returns no frame and no error, call it again.
4. On stop or error, close the stream before closing the session.

To exclude recording controls, create their windows before recording. On the AppKit thread, read
`platform.capture_window_id(w)` for each control. Zero means the window has no usable number.
Pass the numbers in `Stream_Options.exclude_windows` for a display or region. Keep the windows alive
until recording ends. The worker borrows the numbers only during `stream_open`. If a number cannot be
resolved, the call returns `.Gone`. Window streams and other platforms reject exclusions with `.Unsupported`.

The application needs existing Screen Recording permission. Without it, the call returns `.Denied`. If macOS revokes
permission during capture, the worker discards the next frame and stops the stream. Trame never requests permission.

A window stream contains the selected window only. A region stream captures the part of the region on the display
with the largest overlap. If the selected source is gone, the stream returns `.Gone`; it never substitutes the desktop.

`Stream_Options.cursor` controls the pointer. `Stream_Options.fps` sets the maximum frame rate. The worker receives
complete BGRA frames in physical pixels, with logical origin and scale. The timestamps are relative to the first frame.
Copy a frame before it expires if another worker needs to keep it. The stream keeps the last two frames.

Open waits at most five seconds for source selection and start. A frame wait ends at the requested timeout, capped at
five seconds. Close discards pending frames and stops acquisition without waiting for a stop callback.

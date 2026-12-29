# ScreenCaptureKit streams on macOS

The application starts capture on a worker only after the user selects a source and asks to capture it. Trame checks
Screen Recording access without requesting it. It checks access before opening the stream and before returning frames.

The stream uses the same exact display or window filter as still capture. For a region, it uses the display with the
largest overlap and sets the intersection as the source rectangle. A missing source ends the operation. Capture never falls back to the
desktop. macOS 13 still capture can use the first complete frame from the same stream and exact filter.
The preview and the recorder use `output_most_of` with the same output order. Equal overlaps keep the first
output. This lets the user see the exact area before capture starts.

Recording controls must stay out of the picture. Resolve the display and every excluded window from one
shareable content result. A missing control rejects the request. Never retry with an empty exclusion list.
The application keeps these windows alive for the recording. Only their numbers cross the worker boundary.

ScreenCaptureKit delivers samples to a serial queue. Its output object owns a mailbox that keeps only the latest
complete image. Callbacks do not hold a pointer to the worker or its stream state. The worker copies each accepted image
into the common two-frame ring. Presentation time supplies the relative timestamp.

A stopped stream rejects new samples and releases any pending image. A start completion can come after the worker's
deadline. The completion retains the objects it needs and stops an abandoned capture if macOS reports a late start.
The worker does not wait for a stop completion. Synthetic tests exercise these paths without enumerating the desktop.

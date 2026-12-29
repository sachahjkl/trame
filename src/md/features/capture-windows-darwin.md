# Selected window capture on macOS

The application starts capture work after an explicit user action. The capture session never requests Screen Recording access.
Check access before reading the window list, reading the pointer, or resolving a capture source.
If access is absent, return `Denied` for capture. Return an empty list or `false` for calls without an error result.

Use the WindowServer's front-to-back list of visible application windows for selection and pointer hit testing.
Window titles are optional. Keep the owner name when the WindowServer withholds the title.
The pointer and window list use the same top-left desktop coordinate space, including displays with negative origins.

Resolve the chosen ID again through ScreenCaptureKit. A window filter captures the independent window.
An output filter captures the chosen display. Both filters reject a missing ID and never substitute another source.
The still and stream paths share these filters and their geometry.
Use the filter's scale when available. On macOS 13, use the display mode of the display with the largest window overlap.

From macOS 14, use `SCScreenshotManager` for still images. On macOS 13, read one frame from the same exact filter and close the stream.
Preserve window alpha and the window's logical origin when copying pixels.
Bound waits on the worker. Native callbacks must not retain the session or the caller's allocator.

Tests use synthetic window metadata, pointer positions, and image buffers. They never enumerate the desktop, take a screenshot, or request access.

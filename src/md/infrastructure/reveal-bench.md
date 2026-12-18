# Surface transition measurements

A driver can defer compilation until a draw executes. To prepare a transition after a present, submit a
transparent tile without presenting again. The window keeps the current picture. This must not clear the
retained frame or use the initial CPU stage. Measure command latency and the preparation turn separately.

Forcing the translucent depth pass on the preparation tile did not remove the cold window cost.
Turning off depth for software windows reduced startup time, but made every subsequent preview frame slower.

The opt-in renderer benchmark draws real captures through the same transition entry points that applications use.
It checks the recorded draw type so a missing shader cannot make an effect look faster.
Reduced motion and the missing-shader fallback share the fade. Keep both cases to detect a change in either path.
An overlay case uses a prepared image as the live frame's draw input so the outgoing-only path also runs.

For Wave, compare the overlay with the incoming draw alone. Use a fixed number of horizontal bands
to approximate the transparent ellipse. The row farthest from the origin bounds each band's cut.
Keep the original shader coordinates and shared clip boundaries so adjacent bands never overlap.
When the last band disappears, keep only the incoming draw. A full rectangle at that point wastes a frame.
The benchmark distinguishes this case from an image fallback by the number of recorded instances.
An early shader return outside the halo was slower on lavapipe: it still ran the fragment wrapper.
Also measure an origin near the lower right. A status bar action leaves much of the ellipse outside the window.

Preload the immutable pixels and warm the renderer before timing. Use the same spread of active phases in each case.
Record caller elapsed time and query timestamps for each frame. Wait outside the caller interval so query coverage is explicit.
Separate the counts by clock. They describe the benchmark's work, not presentation deadlines.

Report the resident surface payload as bytes of retained RGBA and bytes of texture payload.
This keeps the memory measure comparable across renderers even when both sets of bytes use host memory.
The [measurement report](../../../docs/surface-transition-bench.md) records the method and its limits.

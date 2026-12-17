# Surface transition measurements

The opt-in renderer benchmark draws real captures through the same transition entry points that applications use.
It checks the recorded draw type so a missing shader cannot make an effect look faster.
Reduced motion and the missing-shader fallback share the fade. Keep both cases to detect a change in either path.
An overlay case uses a prepared image as the live frame's draw input so the outgoing-only path also runs.

Preload the immutable pixels and warm the renderer before timing. Use the same spread of active phases in each case.
Record caller elapsed time and query timestamps for each frame. Wait outside the caller interval so query coverage is explicit.
Separate the counts by clock. They describe the benchmark's work, not presentation deadlines.

Report the resident surface payload as bytes of retained RGBA and bytes of texture payload.
This keeps the memory measure comparable across renderers even when both sets of bytes use host memory.
The [measurement report](../../../docs/surface-transition-bench.md) records the method and its limits.

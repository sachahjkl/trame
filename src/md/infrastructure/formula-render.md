# Moving rendering primitives into Formula

A program that draws into memory needs neither a window nor a widget toolkit. Formula owns operations
that make sense on that buffer alone. Trame owns window lifetime, input, layout, drawing order and
presentation. Dependencies point from Trame to Formula. A Formula test must run without a Trame checkout.

## First boundary: pixels in memory

The first candidate is the sRGB path in [the CPU stage](cpu-first-frames.md). Compare the actual
`cr_blend` and `cpu_encode_bgra` results before changing them. Trame receives a linear premultiplied
clear color. Formula receives straight sRGB. Convert at the boundary, once. The stored pixels are
premultiplied RGBA floats. Rounding them to bytes after each draw changes translucent overlaps.
The packed RGB canvas cannot represent this alpha. A codec's straight RGBA bytes are not a window buffer.

Use two small scenes so every byte is explainable:

- Clear a 3 × 2 surface to transparent. Draw half-alpha red over [-1, 0, 2, 2), then half-alpha
  blue over [1, 1, 4, 3). The overlap in the second row has BGRA bytes 80 00 40 BF in hex.
  The rightmost pixel of the first row stays transparent. This distinguishes order, clipping and alpha.
- Clear to opaque sRGB (1, 0.5, 0.25). Each pixel is 40 80 FF FF. Trame writes tight rows.
  Formula must also write two rows at byte offsets 0 and 16 into 28 bytes. The four padding bytes
  must retain their initial value. No trailing padding is required.

The caller owns the frame and the destination. Reject invalid extents or insufficient capacity before
writing. Do not retain a destination pointer after encoding. A resize changes the borrowed surface;
the application must finish outstanding work before reusing its storage. The software path needs
no process-wide device, worker pool, file access or per-draw allocation.

## What stays local

Backend selection is explicit. Compiling a software-only program must not link a GPU driver.
A requested backend that is unavailable must report that fact. A GPU implementation can expose
capabilities without making CPU drawing pretend to support shaders, fences or swap chains.
Keep the [existing GPU backends](gpu-backends.md) in Trame until there is an equivalent implementation.
Keep the linear-light path, glyph coverage, texture mirroring, frame pacing and CPU-to-GPU handoff here.
The minimal window can present a packed buffer directly. Adding a float framebuffer just to clear
that window costs another 16 bytes per pixel.

## When to remove code

Pin a tested Formula revision before importing its API. Compare identical inputs and byte outputs,
then run the existing CPU versus GPU scenes. Measure allocations, peak storage and frame time on the
same machine and build profile, including a flat frame and one with frequent color changes.
Trame reuses the last packed value for runs of equal pixels. Check that cost before replacing its loop.
Remove a duplicate only when the replacement preserves behavior and has no unexplained regression.
Do not keep a second implementation behind a version switch.

Apply the same test to image codecs, geometry and font primitives. A shared name is insufficient:
compare format coverage, failure behavior, precision, allocation ownership and a real caller first.
Keep file discovery, thumbnail policy, font fallback and UI-specific behavior in Trame.

For example, [image decoding](../../image/decode.fm) already uses Formula for BMP and optional
JPEG decoding. A replacement for the native JPEG path must preserve scaled decoding and the peak
memory limit. For color, [the renderer](../../render/render.fm) deliberately accepts out-of-range
values in `srgb_decode`. A clamped conversion changes authored colors. For text, compare glyph
coverage before changing the rasterizer. Font discovery and shaping are separate decisions.

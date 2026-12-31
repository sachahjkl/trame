# Metal on Apple Silicon

Trame selects Metal on macOS. The first implementation reuses Trame's CPU rasterizer for quads, glyphs and images.
Metal copies each BGRA8 frame from a shared upload texture into an offscreen texture or an AppKit drawable.
The experimental Bento path renders the upload into the target instead. Both paths use the same drawing commands and color conversion.

## Window and offscreen rendering

AppKit owns the `CAMetalLayer` and sets its size in backing pixels.
Trame sets the layer's Metal device and pixel format, and enables blit access to the drawable.
Trame requests a drawable on a worker when a window owes a frame. The AppKit thread stays available while Metal waits.
The host retains the redraw and any pending capture until the drawable is ready.
Destroy the rendering surface before the AppKit window.

If you render a window without Host, poll and process input and timers as usual. Resize the renderer to the current window size.
Call `render.window_frame_ready(r, w)` when a redraw is due, before `draw.begin_frame` or `render.frame_begin`.
If it returns false, keep the redraw due. Use the existing platform event loop before trying again.
A negative `retry_ms` means to wait for an event. The worker wakes the window when the request finishes.
During live resize, the same completion can run the window's frame callback in AppKit's tracking loop.
The callback can continue the redraw even when the pointer stops moving before the border is released.
A positive `retry_ms` sets the maximum wait, alongside your own timer deadlines.
Record and present when readiness returns true. The check always returns true for offscreen and non-Metal rendering.
Pass `request = false` to check without starting an acquisition. The passive check leaves a ready drawable in place.
If it returns `false, 0`, a visible surface can request a drawable now. Pending, hidden and retry results are the same in both modes.

Use `render.init_offscreen` for a BGRA8 framebuffer. Keep the `software` and `half_float` options off.
Use `render.read_pixels` to read RGBA8 bytes from the Metal texture after the copy completes.
Each `frame_end` replaces the previous offscreen result. If submission fails, `read_pixels` returns `nil`.
If `render.cpu_frame_exact` is false, a successful submission still exposes the pixels that the CPU drew.
A skipped offscreen submission fails its requested capture. An earlier submitted capture remains available.
Run readback on the renderer's worker thread. Readback waits up to five seconds for the command.

## Measure frame recording

Build with `-D TRAME_FRAME_TIMINGS=true` to enable this diagnostic. Read `render.frame_stats(r).timings` after
`frame_end`, and guard reads of its fields with `#if render.FRAME_TIMINGS`. The flag is off by default.
Other backends return zero timings when the flag is on.

The sample uses elapsed CPU milliseconds. `recorded` marks a recording attempt, including a failed attempt.
A clear-only frame can record during `frame_end`. `previous_pending` is true if the preceding offscreen command
exists and its status is below `MTLCommandBufferStatusCompleted` when recording starts. The command can finish
immediately after the sample.

| Field | Scope |
|---|---|
| `record_ms` | The full layer recording call, including CPU fallback. |
| `command_ms` | The `commandBuffer` call for the frame. |
| `target_ms` | Allocation of new frame attachments by the render encoder. |
| `buffer_ms` | Frame buffer acquisition and data copies, including retained heap uploads when needed. |
| `texture_ms` | Resolution of new or dirty sample textures, including transfers and blit encoding. Cache hits are excluded. |
| `drawable_ms` | The `nextDrawable` call on the worker. |
| `request_to_render_ms` | From drawable request to `frame_begin`, including worker and event loop delays. |
| `intermediate_ms` | Creation of the intermediate texture for the final conversion. |
| `compose_ms` | Final conversion, blit or composition, and any capture encoding. |
| `commit_ms` | Handler registration, scheduling drawable presentation, and committing the command buffer. |
| `targets` | Frame attachments successfully allocated in the measured encoder path. |
| `textures` | New or dirty sample textures successfully resolved. |
| `cpu_runs` | Runs that call the CPU rasterizer. |

The recording times are parts of `record_ms`. The times from `drawable_ms` through `commit_ms` are separate
from recording. `request_to_render_ms` includes `drawable_ms`; do not add them. Both stay at zero for offscreen frames.
All five stay at zero if the frame skips submission or fails before commit. The sample excludes GPU
execution, completion waits, pipeline creation and export. It does not read pixels or add synchronization.

To verify the counters on a Mac, add `-D TRAME_FRAME_TIMINGS=true` to the renderer test build below.
Run that executable with `FORMULA_TEST_FILTER=metal_frame_timing_`.

## Draw decoded video

Decode frames on a worker. Pass I420, NV12, P010 or I420_10 planes in `render.Video_Picture`.
Set `size` to the decoded surface size. Set `crop_origin` and `crop_size` to the visible rectangle.
Give each plane its row stride in bytes, including padding. Align each stride to a whole texel.
For NV12 and P010, a chroma texel contains both U and V.

Use `render.video_target_size` to get the dimensions after rotation. Create the texture with `render.create_video_target`.
Reuse it until those dimensions change. Keep the planes valid until `render.video_convert` returns.
If conversion returns `false`, keep the previous picture. Invalid input and a full upload queue both cause refusal.
The renderer accepts up to eight outstanding conversions. It never waits for a slot.

After a successful submission, use `draw.image` with the target. Metal orders conversion, mipmap generation and drawing on the same queue.
The `vs_video` and `ps_video` shaders from `video.bento` apply the crop, rotation, range and color matrix.
They map PQ and HLG to SDR. No converted pixels return to the CPU for drawing.
Release the target with `render.destroy_texture`. Metal retains resources for submitted work.
Native decoder texture handles in `gpu_texture` remain unsupported.

## Export an annotated image

Call `draw.offscreen_begin` for each tile. Draw the image and its annotations, then save the ID from `draw.offscreen_end`.
After the frame, call `render.readback_poll` with each ID. If it returns `.Pending`, try again on a later frame.
On `.Ready`, the caller owns straight RGBA8 pixels in sRGB, including alpha. Release unused IDs with `render.readback_release`.
Pass `os.heap_allocator()` to `render.readback_poll` on the interface thread to take ownership without copying the tile.
Free the pixels with the same allocator. Use other allocators only on a worker.

`render.acquire_readback_target` reserves a target for this operation. Metal uses the CPU rasterizer for these targets.
The visible frame and the exported tiles have separate contents. If a tile requires an unsupported effect, discard the export.

For an annotation with a drop shadow, wrap the drawing in `draw.push_effects` and `draw.pop_layer`.
Use one `draw.filter_drop_shadow` filter directly inside the tile. Keep normal blending, inherited color space and caching off.
The maximum screen-space sigma is 8 pixels. The offset can reach 64 pixels in either direction on each axis.
Include the shape in each tile that its shadow reaches.
The export worker draws the shadow behind the shape and clips the result to the tile.
`render.acquire_readback_shadow` reserves the group inside the active export target. Unsupported groups make the tile fail.

Metal currently redraws the whole frame. It draws atlas and Slug text with grayscale antialiasing.
For visible layers, `draw.push_effects` uses `render.acquire_target` to reserve a pooled texture handle.
Metal applies per-channel LUTs and color matrices in order. It composites nested layers with their opacity and clips.
The CPU rasterizer supplies the ordinary draws before, inside and after each layer.
`render.metal_effect_passes(r)` counts the Metal filter and layer dispatches in the last frame.
It excludes ordinary foreground draws and final color conversion.
Metal uses separable Gaussian passes for small blurs and Dual Kawase passes for large blurs.
It composites drop shadows behind the source. CSS blend modes, including `Plus_Lighter`, operate on straight sRGB colors.
`draw.backdrop` filters a snapshot of the pixels already drawn. Rounded clips also apply to the filtered result.
`draw.push_mask` supports alpha and luminance masks, including text and gradients.
`draw.push_plane` supports perspective transforms, cuts and mipmaps for minification.
`draw.replay` reads recorded pictures from CPU memory, including text on a translated baseline.
The same rasterizer draws pictures inside a Metal layer. Custom shaders remain unsupported.
When the CPU rasterizer skips an unsupported command, Metal still presents the clear and the commands that ran.
`render.cpu_frame_exact` reports that the frame is incomplete.

## Capture with DevTools

`Page.captureScreenshot` reads the finished Metal texture. The frame command buffer copies the requested rectangle to shared memory before presentation.
If the rectangle is empty after clipping, no drawable is available, or the GPU command fails, the capture reports `Failed`.
An omitted rectangle captures the full frame. Rectangles use backing pixels.

On the interface thread, pass `os.heap_allocator()` to `render.capture_poll_raw`.
After the GPU copy completes, Grand Central Dispatch copies the tight BGRA8 rows into a caller-owned slice.
Polling never waits for the GPU or the worker. Use `render.capture_raw_finish` on the encoding worker.
If a caller needs a different allocator, poll on a non-interface thread. This path copies directly into the requested allocation.

Each surface holds its own capture ticket and staging buffer. Canceling a ticket drops the surface's references.
The Metal command buffer retains the staging buffer until the GPU copy completes.
Once the worker owns the buffer, it can finish or skip the copy after the surface closes.

## Verify the renderer

Run this test on a Mac with Metal:

```sh
formula --threads 2 build --test --collection trame=src --collection vendor=vendor src/render -o build/render-metal-test
FORMULA_TEST_FILTER=metal_offscreen_quad_and_glyph ./build/render-metal-test
```

The test checks the clear color, quad clipping, glyph coverage, row orientation and resize in Metal readback.
It also checks an alpha value and the visible parts of an incomplete CPU frame.
It does not open a window.
The expected result is `PASS 1 FAIL 0 TOTAL 1`.

Run the same executable with `FORMULA_TEST_FILTER=metal_capture_`.
The tests check cropped GPU pixels, cancellation, surface switches, device loss and release while a worker owns the buffer.
Run them with the default blit and with `-D TOOLKIT_METAL_COMPOSE=true`.

On an isolated macOS desktop, use `render.present_totals` on the window's renderer to check presentation.
Its first result counts submitted presentations.
Its second result counts callbacks whose drawable reports a positive, finite `presentedTime`.
The call is nonblocking. It includes pending callbacks without consuming them or writing a trace.
Metal's timestamp is host time in seconds. Zero means the drawable has not reached the display or Metal dropped it.
A callback or a completed GPU command alone does not count as a displayed frame.

On Darwin, `render.present_feedback(r)` returns `handler_checked`, `handler_installed`, `displayed` and `without_time`.
The flags tell whether the current Metal target attempted to create a handler and whether it has one.
The counters report callbacks with and without a positive, finite display timestamp for the window in use.
They include callbacks that arrived since the last frame. Reading leaves the counters unchanged and does not log or wait.
An offscreen renderer has no presentation handler. Dropping a window's surface resets the flags and keeps the totals.

Trame registers the same heap block for each drawable on a surface before it schedules presentation.
Metal holds its own block reference. The block owns the counters and does not access the surface or hold a drawable.
If the surface closes before Metal calls the block, each late callback updates only the block's counters.
`CAMetalLayer` controls the drawable pool. Trame does not retain drawables to poll their timestamps.
Build with a Formula compiler that supports Mach-O foreign data imports for the Blocks runtime's `_NSConcreteStackBlock`.

Run the same test executable with `FORMULA_TEST_FILTER=metal_present_handler_requires_display_time`.
This test checks block lifetime, counter reads before and after frame accounting, and surface reset.
It verifies that zero, negative and non-finite timestamps do not increment the display count.
It does not ask WindowServer to display a frame.

If no callback arrives, submitted frames alone do not establish that WindowServer displayed them.

## Verify the Bento path

Keep the blit as the default until the native pixel and window tests pass for the Bento path.
In the pixel test command above, add `-D TOOLKIT_METAL_COMPOSE=true` and use a distinct name for the executable.

On the isolated desktop, prepare the native library with `./build/trame build hello -debug`.
Then build and run the variant without replacing the default Hello executable:

```sh
formula --threads 2 build --emit obj --target darwin \
  --collection trame=src --collection vendor=vendor \
  -D TOOLKIT_METAL_COMPOSE=true examples/hello -o build/hello-metal.o
clang -arch arm64 -mmacosx-version-min=13.0 build/hello-metal.o \
  build/native/darwin-arm64/libtrame_native.a -lobjc \
  -framework AppKit -framework CoreFoundation -framework CoreGraphics \
  -framework CoreText -framework Foundation -framework Metal -framework QuartzCore \
  -o build/hello-metal
./build/hello-metal --check-display
```

The pipeline uses `vs_mip` and `ps_copy` from `src/render/mip.bento`. The fragment shader reads one texel at each pixel.
It writes directly to the BGRA8 attachment with blending off. It needs no sampler, intermediate target or second upload.
`CAMetalLayer.framebufferOnly` stays off so a requested capture can read the final drawable in either mode.

Generate or compare the checked-in `.metallib` files with `./build/shaders metal` or `./build/shaders metal -check`.
Shokado 0.1.1-alpha emits `.metallib` containers with `--target=air --env=macos13`.
Use the existing pinned tools on Linux or Windows. Trame does not fetch a pinned native macOS build of Shokado.
Metal loads the libraries at runtime without a shader compiler.

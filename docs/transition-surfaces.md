# Surface transitions

`trame:transition` composes captured application content during a change of surface. The caller decides when the
incoming frame is ready and supplies the presentation clock.

## Reveal a live window

Keep a `host.Frame_Transfer` in the outgoing client. Call `host.frame_request` between frames.
Pass the window and the pointer position in window pixels. Call `host.frame_collect` after each frame.
On the transfer worker, call `host.frame_save` with the private handoff directory.
If the window cannot supply a frame within 750 ms, continue without a picture.
After the worker stops, call `host.frame_cancel` before closing the window.

Keep a `reveal.Reveal` in the incoming client. Call `reveal.load` on its startup worker.
On the render thread, call `reveal.tick` before showing the window and after each frame.
Pass a paint callback that calls `reveal.paint` for the same view. The host draws the current
interface first. The callback draws the outgoing frame over it. Call `reveal.commit` after the
handoff succeeds. Call `reveal.release` before destroying the window.

With full motion, the first held frame also draws a transparent 8 × 8 tile with the effect shader.
This lets the driver prepare the pipeline before the animation starts. The old client still owns the session.
If the application commits without a held frame, the first active draw pays that cost.

For example, use the same callback for a linear wave or an eased materialization:

```formula
reveal.tick(&view, window, paint, .Materialize, 420, motion = .Full, curve = .Out)
```

The curve uses `ui.Ease`. It changes the position at a given time, not the duration.
Use `.Reduced` for a fade of at most 120 ms. Use `.None` to skip composition.

The outgoing frame contains private window content. Use a separate directory for each handoff.
The reader removes the image. On failure, the handoff owner removes the directory.
The host accepts at most 16,777,216 pixels. For a different aspect ratio, it shows the live view
without stretching the old text. See [the handoff protocol](handoff.md) and
[the timing results](surface-transition-bench.md).

## Set up the captures

Call `transition.create_shader(renderer)` once for each renderer. Pass `0` in its place to use the image fallback.
Destroy the handle with `render.destroy_app_shader` before destroying the renderer.

Set each `transition.Surface` to the capture's `pixels`, `width` and `height`. Use opaque straight RGBA8 with tight rows.
Keep the pixels unchanged while the surface is in use. Call `transition.prepare(renderer, &surface)` to upload the
pixels before the first frame if they are available. An active draw can also upload a new surface or restore it after
device loss.

Call `transition.release(&surface)` when the transition stops or the capture changes. This releases the texture lease
and clears the surface. The caller still owns the pixel storage.

## Draw the transition

```formula
fraction := transition.progress(present_ns, start_ns, 720, motion)
if transition.composite(dc, shader, bounds, &outgoing, nil, action_origin, fraction, .Wave, motion) {
    // Request the next presentation frame.
}
```

Set `start_ns` to the timestamp of the first frame that can reveal the successor. Read both timestamps from the same
monotonic presentation clock. `progress` returns zero at the start and one at the end. It caps the duration at
120 ms for `.Reduced`. It returns one for `.None` or a nonpositive duration.

If the window uses software Vulkan and motion is enabled, queue one worker task after the source appears.
Copy the blend space, half-float flag and effect into the task. On the worker, call
`transition.prepare_overlay(space, half_float, effect)`. It draws text and the effect on a separate device.
The driver can reuse compiled code. A true result confirms submission, not a cache hit.
Create the window shader on demand. Never wait for the worker before drawing the overlay.

After drawing a live overlay at fraction zero, call `transition.prepare_live` with the same context,
shader, bounds, outgoing capture, origin, effect and motion. It records a transparent 8 × 8 tile at the
upper-left corner of the capture. The existing clip still applies, and the draw keeps the original
shader coordinates. Remember a successful call while you reuse the window shader. Reduced motion,
disabled motion, and a missing shader skip the tile.

Draw the live incoming frame first when `incoming` is `nil`. The transition then draws the outgoing capture over it.
If you have both captures, pass `&incoming` to composite them together. This lets effects also distort the incoming
capture. Give `action_origin` in the same local space as `bounds`; the compositor clamps it to those bounds.

- `Wave` draws a refractive ellipse with a narrow spectral rim, centred on the action.
- `Nova` contracts and dims the outgoing window, then reveals live content behind a cyan and violet wave.
- `Scanline` sweeps from the action's side with a short luminous trail.
- `Materialize` dissolves through two scales of spatial noise fixed to the surface.
- `Morph` stretches and shears the surfaces around the action during a dissolve.
- `Chromatic_Reveal` sweeps a diagonal edge with red and blue separation.

`.Reduced` uses an opacity fade. A missing or refused app shader also uses the opacity fade. Draw the transition outside
a kept layer or picture, or change the layer's key each frame. If the aspect changes beyond rounding by one pixel, the
compositor returns `false` so the live frame can resize normally. Uniform zoom can reuse the captures.

At the end, with motion disabled, or when the captures cannot be used, `composite` returns `false` without drawing.
Leave the live frame in place and stop requesting transition frames.

When you use `Host.composite`, draw through the passed context. Clear `Host.composite` when the overlay ends.
Request a final frame if the window's loop does not already schedule one.
With partial redraw on, software Vulkan redraws only the changed parts of the live UI during the overlay.
The host still processes input and builds the UI on each frame. A window capture includes the overlay.

## Platform checks

Vulkan uses the SPIR-V shader. Direct3D 12 uses DXIL. Both come from the same Bento source.
The retained UI and direct presentation copy are software Vulkan optimizations.
On hardware Vulkan, presentation still draws a triangle. This avoids a driver hang observed during resize.

Wayland presentation feedback measures when the compositor shows each frame.
A successful shader validation or a Windows build does not measure presentation.
On native Windows, check the held frame, live changes, resize and final frame with Direct3D 12.
Record display intervals separately from GPU timestamps.

To check the window path on a virtual X11 desktop, run this from the Trame development shell:

```sh
VK_LAYER_VALIDATE_SYNC=1 LP_NUM_THREADS=2 ./build/trame desktop_tests x11
```

The test checks the captured pixels before, during and after a change to the live UI. The desktop tool enables Vulkan
validation and selects lavapipe.

To check a running application, build it with this Trame revision. In the Trame development shell, run it on a test desktop:

```sh
TOOLKIT_VULKAN_VALIDATION=1 VK_LAYER_VALIDATE_SYNC=1 \
VK_DRIVER_FILES="$TRAME_TEST_LAVAPIPE" LP_NUM_THREADS=2 /path/to/application
```

Start a transition, change a visible part of the incoming view, and check that the change appears as the overlay moves.
When the overlay ends, check that only the updated view remains. Check the log for Vulkan validation errors.

## Replay two PNG captures

The offscreen replay program uses the same rendering API. It writes 90 RGBA frames at 60 frames per second to standard
output. Its frame size is the outgoing PNG's size. If needed, it centre-crops and scales the incoming PNG to that size.

In the Linux development shell, build it from the toolkit root:

```sh
formula build --emit obj --collection trame=src --collection vendor=vendor \
    tests/transition_surfaces/replay -o build/transition-replay.o
cc -no-pie build/transition-replay.o -lm -ldl -lpthread -o build/transition-replay
```

Pass the effect name and action coordinates in outgoing image pixels. Set the frame size for FFmpeg to match the
outgoing PNG:

```sh
build/transition-replay before.png after.png wave 43 462 |
  ffmpeg -f rawvideo -pixel_format rgba -video_size 1460x920 -framerate 60 -i - \
    -c:v libx264 -pix_fmt yuv420p -movflags +faststart build/transition-wave.mp4
```

Use `nova`, `scanline`, `materialize`, `morph` or `chromatic-reveal` to replay the other effects. The program opens no window.

## Shader maintenance

After editing `src/transition/surface.bento` or the renderer's application shader interface, regenerate both blobs:

```sh
./build/shaders_tool app surface src/transition/surface.bento src/transition/shaders
```

`tests/transition_surfaces` checks pixels offscreen in both blend spaces. It also checks zoom, motion preferences,
shader fallback and device recovery.

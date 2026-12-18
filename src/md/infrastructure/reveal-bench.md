# Surface transition measurements

A transparent draw on the window queue can still stall the next editor frame. Moving the submit
after presentation only moves the wait. On software Vulkan, use a separate device on a worker.
The worker owns its command pool, queue, textures and fonts. It cannot consume a preloaded device
or replace the window's pipeline cache. The driver can reuse compiled code through its own cache.
The window never depends on completion. If the driver does not reuse code, ordinary drawing still works.

Small glyphs can use curves before their coverage atlas entries arrive. A cold draw of those curves
in a translucent depth pass costs more than the capture itself on lavapipe. To exercise that path,
draw a real glyph over two covering rectangles, with no atlas budget. An empty tile cannot do this.
The transition shader runs in its own pass, without depth, as in a live window.

The worker cannot build the window's pipeline. While the outgoing capture is still shown at
fraction zero, submit a transparent tile through the same draw context as the active effect.
Keep the full bounds and origin for shader coordinates. Limit fragment work with a clip at the
capture's upper-left corner. This prepares the window pipeline during normal submission.

Forcing the translucent depth pass on the preparation tile did not remove the cold window cost.
Turning off depth for software windows reduced startup time, but made every subsequent preview frame slower.

The opt-in renderer benchmark draws real captures through the same transition entry points that applications use.
It checks the recorded draw type so a missing shader cannot make an effect look faster.
Reduced motion and the missing-shader fallback share the fade. Keep both cases to detect a change in either path.
An overlay case uses a prepared image as the live frame's draw input so the outgoing-only path also runs.

For Materialize, bound the two interpolated noise fields by one. The largest rank at the origin
is 0.70. At radius d in units of the shorter side it grows by 0.192 d, up to 0.94.
The outgoing image is transparent when smooth progress passes rank by 0.055. Use that bound
to omit the centre with the same scissors as Wave. At 0.995 the entire overlay is transparent.
Only omit pixels on a live incoming frame. Two captured images still need the incoming sample.

At the start of Materialize, use the lower bound instead. Both noise fields are nonnegative.
At distance d in shorter sides, the rank is at least 0.06 + min(0.192 d, 0.24).
If this exceeds smooth progress by more than 0.05501, both the reveal and the narrower sheen are zero.
The extra 0.00001 protects the threshold against rounding. Skip only the two noise evaluations.
Keep sampling and colour conversion in the same shader. Drawing the outgoing image in separate bands
changed RGBA8 values with translucent pixels, even at 1×.

Inside that radial bound, the coarse noise gives a tighter interval. Each noise field interpolates
four fractional values with smooth weights in [0, 1]. The fine field therefore adds between zero
and 0.64 × 0.28 = 0.1792 to the rank. Skip it only when the whole interval lies more than 0.05501
from smooth progress. If progress is below the interval, set reveal to zero. If above, set it to one.
The sheen is zero in both cases. Elsewhere, keep the original grouping of the two noise terms.
Adding the fine contribution to the lower bound instead can change the rounded rank.
Compare complete frames because adjacent pixels in a SIMD group can take different branches.

Test the interval once around its midpoint. Half the fine contribution is 0.0896.
Only a midpoint within 0.0896 + 0.05501 of progress needs the fine field.
Outside this range the sign of the lower bound minus progress selects the endpoint.
For each noise grid, scale and wrap the two opposite corners once. Each other corner
uses the x and z components of one and the y component of the other. Keep the hash
fold and interpolation order intact.

After sampling, a fully revealed live overlay has zero alpha. Return transparent black even if a
sheen remains: the application shader wrapper multiplies the colour by that zero alpha.
With two surfaces, the incoming sample still matters. At the other endpoint, skip mixing only
for an opaque outgoing sample without sheen. Keep its filtered and displaced coordinates and
return the sample directly only in linear light. In sRGB, use the normal mix and conversion.
At zero reveal the mix keeps the outgoing texel and its unit alpha. This keeps the colour
conversion out of the linear endpoint on software Vulkan. These are exact endpoints,
not thresholds on the animation clock.

For a live Materialize overlay in linear light, the second sample is transparent black.
This effect never splits colour channels. Sample the filtered outgoing surface once at
the original UV. Keep the premultiplied fade before division, including the alpha floor.
Moving the division ahead of the fade can change rounding near the transparent edge.
Select this path before the other effects. Moving the Materialize case to the
front alone saved little on lavapipe. Keep one mask calculation for both paths
so the live and two-surface variants agree on reveal and sheen.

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

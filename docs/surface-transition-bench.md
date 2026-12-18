# Surface transition benchmark

## Reproduce the run

Run from the Trame repository root in the Linux development environment. Build or obtain the native library first.
Set `OUTGOING_PNG` and `INCOMING_PNG` to two captures. Set `VK_DRIVER_FILES` to the lavapipe ICD manifest.
If the Vulkan loader is outside the dynamic linker search path, add its library directory to `LD_LIBRARY_PATH`.

```sh
: "${OUTGOING_PNG:?Set OUTGOING_PNG to the outgoing capture}"
: "${INCOMING_PNG:?Set INCOMING_PNG to the incoming capture}"
: "${VK_DRIVER_FILES:?Set VK_DRIVER_FILES to the lavapipe ICD}"
formula=${FORMULA:-formula}
cc=${CC:-cc}
native_lib=${NATIVE_LIB:-build/native/libtrame_native.a}
fontconfig=${FONTCONFIG_LIB:--lfontconfig}

"$formula" --threads 2 build tools/render_bench --collection trame=src --collection vendor=vendor \
  --release --emit obj -D GPU_TIMING=true -W no-A2004 -o build/render_bench_release.o
"$cc" -no-pie build/render_bench_release.o "$native_lib" \
  -lm -ldl -lpthread "$fontconfig" -o build/render_bench_release

for size in 960x540 1280x720; do
  env -u DISPLAY -u WAYLAND_DISPLAY LP_NUM_THREADS=4 VK_DRIVER_FILES="$VK_DRIVER_FILES" \
    ./build/render_bench_release "-transition:$OUTGOING_PNG" "-incoming:$INCOMING_PNG" "-size:$size" -scale:both -frames:32
done
```

`-W no-A2004` suppresses the compiler diagnostic for an always-true condition in the renderer when `GPU_TIMING=true`.
The same benchmark enables the timestamp queries at run time in a build without that define.

## Method

The renderer uses Vulkan offscreen with an 8-bit target and linear blending. It resizes both captures to the physical frame and sets their alpha to opaque.
The benchmark uploads the captures before four warm-up frames per case.
Each sample draws at the midpoint of one of 32 equal phase intervals. The origin is at 28% of the width and 35% of the height.
The benchmark checks whether `transition.composite` records a shader draw or the expected image fallback.

The overlay draws the prepared incoming texture as the live frame's content, then draws the outgoing-only wave over it.
The `live_only` case draws the same incoming content without the transition. It measures the cost that the shader cannot remove.
Reduced motion and the missing-shader fallback both use the same fade, over the same active phases.
Their frame costs do not measure the reduced-motion duration.

Select cases with `-only:wave_overlay,live_only`. Use `-shot:build/name` to save the 20%, 50% and 80% phases after measurement.
The snapshot output includes the number of pixels inside the application shader scissors.

- **CPU:** Wall time on the caller thread from frame start to submission. It includes any wait for a renderer slot.
- **GPU:** Timestamp difference for the Vulkan frame submit. The benchmark matches each result to its submit number.
- **Budget:** Count samples above 16.67, 8.33 and 6.94 ms, in that order. The CPU and GPU counts are separate.
- **Memory:** Retained capture bytes and the increase reported by `render.texture_memory`. This excludes the frame target, staging memory and allocator overhead.

The benchmark reads back once per case after the timed interval to collect the last timestamp. It prints the number of GPU timestamps received.
The percentiles use sorted sample indices `floor((n - 1) × p)`.
There is no swap chain, compositor, event loop or frame pacing. The results exclude application build work, screenshot decode and capture transfer.

## Initial Workhorse results

Measured on 17 December 2026 on an Intel Xeon E-2388G. Mesa 26.3.2 lavapipe reported `llvmpipe (LLVM 21.1.8, 256 bits)`.
Formula 0.23.0+f7f5bb6 built the optimized benchmark. The SPIR-V SHA-256 was
`6e444c3bdd01f2ecf34cd66e18b35cfa8cdf7c5b198645dfe8a1fad60977cd5e`.
All cases returned 32 CPU samples and 32 GPU timestamps. These are single-run results from a shared machine.
These results predate Wave scissoring. They used a Tower capture (1460×920) and a Formula inspector capture (1160×720).
Their SHA-256 digests are `5268153c7603982b79b96b1f73f256c1f4a40a687fe08971b4006e88365b4955`
and `e61751c5f8eee8e9bf2cd02488428ddbc6b3e6863d850de82a4790e9c62576aa`.

| Logical size | Scale | Physical size | Retained RGBA | Capture textures | Total payload |
|---|---:|---|---:|---:|---:|
| 960×540 | 1× | 960×540 | 4,147,200 B | 4,147,200 B | 8,294,400 B |
| 1280×720 | 1× | 1280×720 | 7,372,800 B | 7,372,800 B | 14,745,600 B |
| 960×540 | 2× | 1920×1080 | 16,588,800 B | 16,588,800 B | 33,177,600 B |
| 1280×720 | 2× | 2560×1440 | 29,491,200 B | 29,491,200 B | 58,982,400 B |

Time columns list p50 / p95 / max in ms. Budget columns list counts over 60 / 120 / 144 Hz, out of 32 samples.

| Physical size | Case | CPU ms | GPU ms | CPU over budget | GPU over budget |
|---|---|---:|---:|---:|---:|
| 960×540 | Wave | 4.829 / 5.178 / 5.553 | 4.658 / 5.012 / 5.410 | 0 / 0 / 0 | 0 / 0 / 0 |
| 960×540 | Scanline | 4.207 / 4.901 / 5.264 | 4.063 / 4.727 / 5.077 | 0 / 0 / 0 | 0 / 0 / 0 |
| 960×540 | Materialize | 4.443 / 4.711 / 5.311 | 4.362 / 4.570 / 5.199 | 0 / 0 / 0 | 0 / 0 / 0 |
| 960×540 | Morph | 4.566 / 4.779 / 6.063 | 4.446 / 4.655 / 5.893 | 0 / 0 / 0 | 0 / 0 / 0 |
| 960×540 | Chromatic Reveal | 4.077 / 4.632 / 4.850 | 3.938 / 4.501 / 4.711 | 0 / 0 / 0 | 0 / 0 / 0 |
| 960×540 | Wave overlay | 10.697 / 12.755 / 13.019 | 10.473 / 12.531 / 12.728 | 0 / 32 / 32 | 0 / 32 / 32 |
| 960×540 | Reduced motion | 10.399 / 12.243 / 13.145 | 10.243 / 12.109 / 13.011 | 0 / 32 / 32 | 0 / 32 / 32 |
| 960×540 | Missing shader | 10.582 / 12.345 / 12.648 | 10.428 / 12.204 / 12.545 | 0 / 32 / 32 | 0 / 32 / 32 |
| 1280×720 | Wave | 6.996 / 7.931 / 8.886 | 6.835 / 7.766 / 8.713 | 0 / 1 / 22 | 0 / 1 / 10 |
| 1280×720 | Scanline | 6.972 / 7.497 / 8.127 | 6.833 / 7.296 / 7.969 | 0 / 0 / 24 | 0 / 0 / 9 |
| 1280×720 | Materialize | 8.016 / 8.742 / 9.117 | 7.794 / 8.570 / 8.949 | 0 / 9 / 32 | 0 / 6 / 32 |
| 1280×720 | Morph | 8.106 / 10.695 / 11.013 | 7.907 / 10.581 / 10.920 | 0 / 10 / 32 | 0 / 9 / 32 |
| 1280×720 | Chromatic Reveal | 7.103 / 8.043 / 8.902 | 6.999 / 7.766 / 8.415 | 0 / 2 / 24 | 0 / 1 / 18 |
| 1280×720 | Wave overlay | 15.418 / 18.626 / 19.368 | 15.398 / 18.490 / 19.222 | 11 / 32 / 32 | 11 / 32 / 32 |
| 1280×720 | Reduced motion | 18.410 / 20.307 / 22.157 | 18.182 / 21.952 / 22.448 | 32 / 32 / 32 | 32 / 32 / 32 |
| 1280×720 | Missing shader | 17.747 / 19.344 / 20.475 | 17.620 / 19.173 / 20.320 | 32 / 32 / 32 | 32 / 32 / 32 |
| 1920×1080 | Wave | 15.961 / 17.427 / 19.620 | 15.718 / 17.256 / 19.413 | 9 / 32 / 32 | 9 / 32 / 32 |
| 1920×1080 | Scanline | 15.994 / 18.295 / 19.193 | 15.720 / 17.930 / 18.937 | 6 / 32 / 32 | 5 / 32 / 32 |
| 1920×1080 | Materialize | 17.889 / 21.330 / 23.439 | 17.676 / 21.666 / 23.211 | 32 / 32 / 32 | 30 / 32 / 32 |
| 1920×1080 | Morph | 18.396 / 20.834 / 21.980 | 18.221 / 20.692 / 21.783 | 32 / 32 / 32 | 32 / 32 / 32 |
| 1920×1080 | Chromatic Reveal | 16.032 / 18.341 / 21.174 | 15.852 / 18.171 / 21.047 | 8 / 32 / 32 | 8 / 32 / 32 |
| 1920×1080 | Wave overlay | 33.519 / 36.994 / 37.547 | 33.182 / 36.835 / 37.355 | 32 / 32 / 32 | 32 / 32 / 32 |
| 1920×1080 | Reduced motion | 41.005 / 48.709 / 64.755 | 40.860 / 48.559 / 64.608 | 32 / 32 / 32 | 32 / 32 / 32 |
| 1920×1080 | Missing shader | 39.717 / 41.334 / 42.020 | 39.406 / 41.132 / 41.740 | 32 / 32 / 32 | 32 / 32 / 32 |
| 2560×1440 | Wave | 28.227 / 30.784 / 33.740 | 28.021 / 30.538 / 33.537 | 32 / 32 / 32 | 32 / 32 / 32 |
| 2560×1440 | Scanline | 28.545 / 30.075 / 36.332 | 28.389 / 29.933 / 36.129 | 32 / 32 / 32 | 32 / 32 / 32 |
| 2560×1440 | Materialize | 35.834 / 80.547 / 128.327 | 37.170 / 78.067 / 128.003 | 32 / 32 / 32 | 32 / 32 / 32 |
| 2560×1440 | Morph | 45.486 / 143.401 / 166.800 | 47.602 / 134.458 / 166.483 | 32 / 32 / 32 | 32 / 32 / 32 |
| 2560×1440 | Chromatic Reveal | 36.870 / 46.190 / 47.537 | 37.340 / 45.891 / 47.282 | 32 / 32 / 32 | 32 / 32 / 32 |
| 2560×1440 | Wave overlay | 93.807 / 147.545 / 166.925 | 93.121 / 118.723 / 166.629 | 32 / 32 / 32 | 32 / 32 / 32 |
| 2560×1440 | Reduced motion | 73.921 / 88.703 / 147.814 | 73.665 / 78.015 / 111.267 | 32 / 32 / 32 | 32 / 32 / 32 |
| 2560×1440 | Missing shader | 74.061 / 88.790 / 93.461 | 73.898 / 87.869 / 93.299 | 32 / 32 / 32 | 32 / 32 / 32 |

The five two-capture shaders stayed below the 60 Hz budget at both 1× sizes. They all stayed below the 144 Hz budget at 960×540.
At 1920×1080 each shader exceeded the 60 Hz budget on both clocks. At 2560×1440 all measured frames exceeded it.
The overlay and the two fade paths exceeded the 120 Hz budget even at 960×540.

Lavapipe runs the timestamped Vulkan commands on CPU cores. The caller can wait for that work, so do not add the two times.
The counts do not measure display deadlines. They do not predict frame rates or memory residency on a hardware GPU.

## Wave overlay: omit the revealed area

The overlay still draws the original Wave shader at its full bounds. Up to four disjoint scissors omit pixels inside the fully revealed area.
The shader keeps its original coordinates and the same refraction at the front. The incoming frame remains the application content underneath it.
This path needs a translation or uniform scale. It uses one full rectangle when the area saved is small.

Set `OUTGOING_PNG` to the Tower trial's `01-initial.png`. Set `INCOMING_PNG` to its `03-committed.png`.
Both captures are 1460×920. Their SHA-256 digests are `874faae3d40c6e87e637eb840041685d68eece1705653ed15c8c40316242dda2`
and `601492d1b27ac45a8a828b427dfd349a7bff6d58ba39234e10b6f937f17d74a9`.

```sh
for size in 960x540 1280x720; do
  env -u DISPLAY -u WAYLAND_DISPLAY LP_NUM_THREADS=4 VK_DRIVER_FILES="$VK_DRIVER_FILES" \
    ./build/render_bench_release "-transition:$OUTGOING_PNG" "-incoming:$INCOMING_PNG" "-size:$size" \
    -scale:both -only:wave_overlay_pair -frames:32 -shot:build/wave
done

for phase in 20 50 80; do
  cmp "build/wave-wave_full_rectangle-2560x1440-$phase.png" "build/wave-wave_scissored-2560x1440-$phase.png"
done
```

In the paired case, one renderer draws the full rectangle and the scissored rectangle at each phase.
The draws alternate which path runs first. The exact same shader and incoming content run in both draws.
The table reports matched GPU timestamps only. The caller can wait on an earlier frame from either path, so the pair does not isolate caller time.

Measured on workhorse on 18 December 2026 with lavapipe limited to four workers. The process affinity was CPUs 0, 2, 3, 4 and 6.
All rows have 32 matched pairs. The counts are samples over the 60 / 120 / 144 Hz budgets.

| Physical size | GPU p50 full → scissored | GPU p95 full → scissored | Over budget full → scissored |
|---|---:|---:|---:|
| 960×540 | 10.23 → 8.44 ms | 11.00 → 12.14 ms | 0 / 32 / 32 → 0 / 17 / 24 |
| 1280×720 | 16.45 → 14.12 ms | 19.72 → 17.99 ms | 15 / 32 / 32 → 6 / 32 / 32 |
| 1920×1080 | 35.83 → 28.87 ms | 44.98 → 42.45 ms | 32 / 32 / 32 → 32 / 32 / 32 |
| 2560×1440 | 63.35 → 52.02 ms | 71.83 → 69.69 ms | 32 / 32 / 32 → 32 / 32 / 32 |

A second run of the published command produced the same scissor areas under higher machine load. All rows again have 32 matched pairs.

| Physical size | GPU p50 full → scissored | GPU p95 full → scissored | Over budget full → scissored |
|---|---:|---:|---:|
| 960×540 | 28.49 → 25.21 ms | 46.79 → 39.86 ms | 32 / 32 / 32 → 31 / 32 / 32 |
| 1280×720 | 45.96 → 42.67 ms | 69.76 → 70.46 ms | 32 / 32 / 32 → 32 / 32 / 32 |
| 1920×1080 | 82.98 → 68.92 ms | 107.45 → 100.96 ms | 32 / 32 / 32 → 32 / 32 / 32 |
| 2560×1440 | 127.35 → 112.60 ms | 192.12 → 146.86 ms | 32 / 32 / 32 → 32 / 32 / 32 |

At 2560×1440 the full rectangle covers 3,686,400 pixels. The scissors cover 3,236,093 at 20%, 1,500,342 at 50%, and 285,120 at 80%.
This count measures rectangle area; the Vulkan driver decides how to execute the fragments.

Separate unpaired runs were noisy. At 2560×1440 the median caller time ranged from 75.5 to 81.8 ms before and from 79.6 to 93.8 ms after.
The median GPU time of the incoming content alone ranged from 53.4 to 66.8 ms in those runs.
Those runs do not establish a caller-time improvement. In the first paired run, the 1440p GPU maximum rose from 83.1 to 96.8 ms.

The 36 before/after PNGs of the five effects and the Wave overlay matched byte for byte at 640×360 and 1280×720.
The 12 pairs of overlay PNGs from the published command also matched at the four physical sizes in the table.
The two shader binaries and their fingerprint are unchanged. The shader tool's check, `spirv-val`, `dxv` and the seven transition tests passed.

## Eight bands and pixel-aligned images

Compare the four-strip renderer at `f526ad07` with the eight-band renderer using the same updated benchmark.
Build both in release mode. Use the same two Tower captures before and after the signed update.
Run each binary separately with `LP_NUM_THREADS=4` and `16`, at `-size:1920x1080` and `-size:2560x1440`.
Pass `-scale:1 -only:wave_overlay,wave_corner,live_only -frames:32` and the two PNG arguments above.
The corner case starts at (94%, 97%), near a status bar action. The other overlay starts at (28%, 35%).
The baseline ran first at 1080p and second at 1440p. These are separate runs, not paired samples.

Vulkan timestamps on llvmpipe (LLVM 21.1.8, 256 bits) measure software rendering.
All times are milliseconds. Counts are frames above the 60/120/144 Hz budgets after the change.

| Threads | Size | Case | GPU median before → after | GPU p95 | Over budget | Caller median |
|---:|---|---|---:|---:|---:|---:|
| 4 | 1920x1080 | wave_overlay | 26.900 → 20.654 | 31.247 | 31/32/32 | 21.044 |
| 4 | 1920x1080 | wave_corner | 28.386 → 21.756 | 31.250 | 29/32/32 | 22.221 |
| 4 | 1920x1080 | live_only | 20.081 → 16.687 | 16.956 | 18/32/32 | 16.874 |
| 4 | 2560x1440 | wave_overlay | 48.391 → 36.599 | 55.291 | 32/32/32 | 36.868 |
| 4 | 2560x1440 | wave_corner | 49.938 → 38.139 | 55.279 | 32/32/32 | 39.107 |
| 4 | 2560x1440 | live_only | 35.169 → 29.674 | 30.057 | 32/32/32 | 29.861 |
| 16 | 1920x1080 | wave_overlay | 12.437 → 9.435 | 14.436 | 0/22/32 | 9.922 |
| 16 | 1920x1080 | wave_corner | 12.566 → 10.146 | 14.142 | 0/23/32 | 10.338 |
| 16 | 1920x1080 | live_only | 8.772 → 7.737 | 7.941 | 0/0/32 | 7.827 |
| 16 | 2560x1440 | wave_overlay | 21.635 → 17.023 | 25.050 | 17/32/32 | 17.281 |
| 16 | 2560x1440 | wave_corner | 22.364 → 17.827 | 25.202 | 19/32/32 | 18.152 |
| 16 | 2560x1440 | live_only | 15.752 → 13.751 | 14.091 | 0/32/32 | 13.841 |

Both origins met the 60 Hz budget at 1080p with 16 threads on both clocks.
At 1440p the corner case exceeded 16.67 ms on 19 GPU samples and 21 caller samples.
Neither overlay met the 120 or 144 Hz budget throughout a run. These figures exclude display presentation.

The two RGBA captures occupied 16,588,800 bytes at 1080p and 29,491,200 bytes at 1440p.
Texture payloads occupied the same amounts. The bands use a fixed stack array and no extra textures.
The 36 PNG pairs matched at 20%, 50% and 80% for both origins and the incoming image alone,
at 960×540 and 1280×720 with both scales. The fractional-scale test also compares 99% with the full shader.
At 1440p and 2×, the eight bands covered 959,323 pixels at 50%, down from 1,500,342 with four strips.

## Plume: warm Markdown preview

The headless Sway run used Plume `41578f4`, Mesa 26.3.1 lavapipe, 16 threads and a 60 Hz output.
Each case used a fresh profile, one cold opening and six warm openings. The preview lasted 320 ms.
Vulkan timestamps separated the interface, Materialize and the swap chain pass. Sum all segments
of each pass per frame before taking medians. Queries can change scheduling. Times below are in ms.

| Size | Trame 57f44ce5 total | Without overlay | Direct copy total | Direct copy and bands total |
| --- | ---: | ---: | ---: | ---: |
| 1920×1080 | 16.52 | 10.30 | 15.83 | 15.37 |
| 2560×1440 | 28.81 | 17.32 | 26.73 | 26.99 |

The control omitted only the overlay between progress zero and one. No warm frame used the Slug
curve pipeline. The interface alone took 8.28 and 13.83 ms on the reference run.
Direct presentation on software Vulkan reduced the swap chain pass from 1.75 to 0.56 ms and
from 3.12 to 0.81 ms. Five screenshots matched exactly before and after a window resize.

At progress 0.75 or later, the median Materialize pass fell from 5.83 to 1.31 ms at 1080p
and from 10.35 to 1.47 ms at 1440p. The bands do not reduce the cost of the early frames.
The whole-animation median at 1440p did not improve over direct copy alone. With both changes,
59 of 91 intervals at 1080p and all 67 at 1440p exceeded 16.67 ms. The compositor reported
median intervals of 17.66 and 28.52 ms, including the first and last frames.

## Plume: compositor feedback with a retained interface

The prototype reused the live interface when only the overlay changed. The median Vulkan time was
7.49 ms at 1080p and 13.03 ms at 1440p. These figures include both copies and the overlay.

For the integrated version, measure the interval between consecutive Wayland presentation timestamps.
Match each timestamp to its frame by feedback ID. Include both ends of each transition.
Use one cold opening and four warm openings per size and binary. The table covers the warm openings.
The candidate used no extra per-pass Vulkan queries. The reference was the earlier instrumented Plume
binary with Trame `57f44ce5`. Both ran on the same 60 Hz headless Sway output with software Vulkan.

| Size | Trame | Median (ms) | 95th percentile (ms) | Intervals above 16.67 ms |
| --- | --- | ---: | ---: | ---: |
| 1920×1080 | 57f44ce5 | 19.85 | 34.77 | 54/58 |
| 1920×1080 | 2aa858cf | 17.77 | 26.74 | 36/65 |
| 2560×1440 | 57f44ce5 | 30.31 | 51.16 | 40/40 |
| 2560×1440 | 2aa858cf | 16.05 | 30.26 | 27/60 |

A separate run replaced the timer with `ui.keep_animating()`. Its medians were 20.78 and 18.02 ms.
Keep the timer. Neither size met the 60 Hz budget consistently. This output cannot test 120 or 144 Hz.

## Plume: waiting before the next draw

A fresh comparison on the same headless output traced the host, the pacer, the Vulkan present call
and Wayland feedback. Each run used Plume `41578f4`, one cold opening and four warm openings.
The baseline used Trame `2aa858cf`. The prototype skipped the just-in-time delay during composition.
It kept the frame rate cap, the swap chain wait and the Wayland frame callback.

| Size | Delay | Warm intervals above 16.67 ms | Median (ms) | 95th percentile (ms) |
| --- | --- | ---: | ---: | ---: |
| 1920×1080 | Enabled | 26/64 | 16.05 | 29.77 |
| 1920×1080 | Skipped | 1/80 | 16.02 | 16.06 |
| 2560×1440 | Enabled | 34/59 | 17.79 | 31.25 |
| 2560×1440 | Skipped | 10/73 | 16.04 | 17.07 |

The table includes the first and last intervals. Between positive progress and 75%, the pacer
took a median of 13.00 ms at 1080p and 6.16 ms at 1440p. It planned waits of 12.96 and 6.15 ms.
Skipping the delay reduced both medians to less than 0.01 ms. At 1440p, the first animated frame
still took a median of 22.64 ms after the snapshot. A faster start alone cannot cover that cost.

## Integrated software Vulkan pacing

Trame `14285a05` skips the delayed start only for composition on software Vulkan. Plume `41578f4`
ran with Wayland presentation feedback and no extra per-pass queries. The first run overlapped
the Tower test suite. After the suite exited, the same binary and Markdown file ran again.
Each size had one cold opening and four warm openings per run. Only warm intervals appear below.

| Size | Tower tests | Above 16.67 ms | Median (ms) | 95th percentile (ms) |
| --- | --- | ---: | ---: | ---: |
| 1920×1080 | Running | 3/80 | 16.02 | 16.06 |
| 1920×1080 | Finished | 1/80 | 16.04 | 16.06 |
| 2560×1440 | Running | 30/68 | 16.21 | 25.39 |
| 2560×1440 | Finished | 15/72 | 16.04 | 22.59 |

After the suite exited, all four first intervals at 1440p exceeded the budget. Their median was
22.75 ms. The median time from the snapshot presentation to the next request was 1.48 ms.
No interval ending at or above 75% progress exceeded the budget at either size.
The first cold intervals were 44.16 and 54.08 ms. These measurements cover a 60 Hz headless output.

## Plume: the first animated frame at 2560×1440

The first two animated frames reached the compositor 22.75 and 16.76 ms after their predecessors
in the isolated run. Plume asked for presentation after 1.48 and 1.44 ms, respectively.
To separate the remaining work, a new run timed all four Vulkan stages of each frame.
Both runs below used Plume `41578f4`, Trame `14285a05` and six warm openings after one cold opening.
The control drew the outgoing image instead of Materialize on the first animated frame only.

| Frame | Live UI (ms) | Overlay (ms) | Base copy (ms) | Swap copy (ms) | Total (ms) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Snapshot | 14.48 | 13.03 | 0.86 | 0.86 | 29.20 |
| First animated frame | 8.07 | 12.31 | 0.89 | 0.85 | 22.12 |
| Second animated frame | 1.68 | 12.35 | 0.98 | 0.87 | 16.04 |
| Control, first frame | 7.71 | 12.94 | 0.87 | 0.82 | 22.39 |

Each column gives its own median. The shader took 12.23 and 12.26 ms on the first two animated frames.
The extra work on the first frame came from the live UI. The control changed the first presentation
interval from 24.10 to 24.32 ms. These traces include Vulkan query barriers.

## Materialize: skip noise before the reveal

The two noise fields are nonnegative. Let `d` be the distance from the origin divided by the shorter side.
The rank is at least `0.06 + min(0.192 * d, 0.24)`. The reveal and sheen have half-widths of 0.055 and 0.047.
If the lower bound exceeds smooth progress by more than 0.05501, both are zero.
The margin of 0.00001 covers rounding. The shader skips both noise evaluations and keeps the same sampling and colour conversion.

The comparison used Trame `2aa858cf` and Shokado 0.1.1-alpha. Both shaders drew the full rectangle without an incoming texture.
The reference and candidate matched in all 461,260,800 RGBA8 bytes across 65 frame pairs.
The input fractions were 1%, 4%, 5%, 10%, 15%, 20%, 25%, 30%, 32%, 33%, 50%, 75% and 95%.
The alpha ramp covered 0 through 255 at 960×540 (1×) and 1920×1080 (1.25×).
Each size used a live image with origin (0.94, 0.97) and transparent black with origin (0.28, 0.35).
The fifth case used an opaque 2560×1440 capture over the live image at 1×.

The table gives offscreen Vulkan timestamps in milliseconds for the fifth case on Mesa 26.3.1 lavapipe with 16 workers.
Each fraction had 32 pairs after warm-up. The shaders alternated drawing first. The fraction precedes smoothstep.

| Fraction | Reference median | Radial median | Reference p95 | Radial p95 |
| ---: | ---: | ---: | ---: | ---: |
| 1% | 26.569 | 24.916 | 27.264 | 25.602 |
| 5% | 27.581 | 25.517 | 44.834 | 43.435 |
| 10% | 27.006 | 25.282 | 38.849 | 27.277 |
| 20% | 27.375 | 25.772 | 29.000 | 27.849 |
| 30% | 27.111 | 26.520 | 27.522 | 27.148 |
| 50% | 26.636 | 26.759 | 27.464 | 27.422 |

The median fell by 1.603 to 2.064 ms at the first four fractions. At 50% it rose by 0.123 ms.
The timestamps include the live image draw. They exclude snapshot transfer, `QueuePresent` and the compositor.
They do not measure the interval from the snapshot to the first presented effect.

## Plume: the Markdown column on the first frame

A separate run used Plume `41578f4`, Trame `14285a05` and the same shader in both variants.
Each variant opened the preview once cold and six times warm at 2560×1440.
The scroll box had no measured width on three warm reference openings.
Its parent already measured 2560×1376. On the next frame, the column margin grew from 0 to 840 pixels.
The table and code blocks invalidated both their old and new positions.

| Warm opening | Count | Median rectangles | Median pixels drawn for the UI | Median UI time (ms) |
| --- | ---: | ---: | ---: | ---: |
| Reference, no measured width | 3 | 13 | 1,193,897 | 7.81 |
| Reference, measured width | 3 | 1 | 3,456 | 1.76 |
| Use the matching parent width until layout | 6 | 3 | 3,696 | 2.11 |

With the parent width, the margin started at 840 pixels. The longest first presentation interval
fell from 25.42 to 20.43 ms across the six warm openings. These runs include Vulkan timestamp queries.
After scrolling a settled preview and reopening it, both variants showed block 8 at the same offset of 11 pixels.
The content matched at the top, after scrolling and after reopening. The 9-pixel scrollbar strip differed.
The corrected preview matched its own pre-close image, including the scrollbar.

## Plume: centred column and radial bound together

Plume `b8247ab` and Trame `e42c2e36` ran on the same headless Sway output at 60 Hz with 16 lavapipe workers.
Each size had one cold opening and four warm openings. All ten openings returned presentation feedback
for every sampled frame. The measurement used Wayland presentation timestamps without Vulkan queries.

| Size | Warm intervals | Median (ms) | p95 (ms) | Above 16.67 ms | Previous run | First cold interval (ms) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1920×1080 | 80 | 16.05 | 16.06 | 0/80 | 1/80 | 42.07 |
| 2560×1440 | 75 | 16.04 | 17.03 | 6/75 | 15/72 | 48.61 |

At 2560×1440 the four first warm intervals took 16.03, 16.51, 16.04 and 16.03 ms.
The previous median of 22.75 ms fell to 16.04 ms. The six remaining overruns ended between
24.7% and 37.8% progress. The longest interval took 17.45 ms.
The first Vulkan presentation followed the initial CPU text by 4.86 and 4.82 seconds respectively.
This run does not measure native Windows, hardware GPUs or high refresh rates.

## Materialize: bound the second noise field

The six late intervals prompted an offscreen comparison against the radial shader in Trame `e42c2e36`.
After the coarse noise sample, the lower rank bound is `0.64 * (0.72 * coarseNoise) + radial + 0.06`.
The fine noise lies in [0, 1], so the upper bound is the lower bound plus `0.64 * 0.28 = 0.1792`.
If smooth progress lies more than 0.05501 outside this interval, the reveal is fully off or on.
The glow is zero on both sides. The shader skips the fine sample and keeps the original arithmetic elsewhere.

The same five RGBA8 cases as the radial comparison matched in all 567,705,600 bytes across 80 frame pairs.
The input fractions were 1%, 10%, 20%, 24%, 24.7%, 28%, 32%, 33%, 35%, 37.8%, 38%, 40%, 50%, 60%, 75% and 95%.
The alpha ramp ran at 1× and 1.25× over both the live image and transparent black.

The timing run used the opaque 2560×1440 case with origin (0.94, 0.97) and no incoming texture.
Mesa 26.3.1 lavapipe used 16 workers. Each input fraction had 32 pairs with alternating draw order after warm-up.
The table gives offscreen Vulkan timestamps in milliseconds, including the live image draw.

| Fraction | Radial median | Both bounds median | Radial p95 | Both bounds p95 |
| ---: | ---: | ---: | ---: | ---: |
| 24% | 25.279 | 24.929 | 25.989 | 25.390 |
| 28% | 25.902 | 25.330 | 26.492 | 25.822 |
| 32% | 26.311 | 25.996 | 26.929 | 26.778 |
| 35% | 27.622 | 27.130 | 29.391 | 28.645 |
| 38% | 27.107 | 26.487 | 27.948 | 27.287 |
| 40% | 26.999 | 26.553 | 27.832 | 27.092 |
| 50% | 26.650 | 26.490 | 27.264 | 27.168 |

From 24% through 38%, the median fell by 0.315 to 0.620 ms.
Neighbouring SIMD lanes can take different branches. These frame times include that cost on this driver.
The benchmark excludes presentation and cannot show whether the six late intervals now meet the deadline.

### Presentation with the second bound

The first run with Plume `b8247ab` and Trame `ec52d7cc` had no late warm intervals at 1080p (0/80).
At 1440p, 9/71 intervals exceeded 16.67 ms. Five occurred in the last opening, including a 28.33 ms interval.
The cause of that spike is unknown. A second comparison ran both binaries consecutively at 1440p.
Each started with an empty cache, one cold opening and four warm openings on the same headless 60 Hz output.

| Trame | First cold interval (ms) | Warm median (ms) | Warm p95 (ms) | Warm maximum (ms) | Above 16.67 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Radial bound, `e42c2e36` | 48.12 | 16.04 | 16.80 | 17.18 | 4/76 |
| Both bounds, `ec52d7cc` | 54.91 | 16.04 | 16.50 | 16.83 | 2/76 |

The two remaining late intervals ended at 33.8% and 37.4% progress.
The offscreen gain also appeared in the warm p95 of this comparison.
The first cold interval grew by 6.78 ms. Neither run establishes a steady 60 Hz on every opening.

### Prepare the window pipeline on the snapshot

Plume `d3e1fc4` uses Trame `808f915b` to draw a transparent 8 × 8 tile on the first snapshot.
The driver can create the window pipeline before the next request. The worker still prepares the disk cache.
The same headless Wayland test used one cold and four warm openings per size.
All 200 tracked frames received presentation feedback.

| Size | Command to cold snapshot | Command to first effect | First cold interval | Warm p95 | Warm maximum | Warm intervals above 16.67 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1920 × 1080 | 98.12 ms | 114.16 ms | 16.04 ms | 16.06 ms | 16.06 ms | 0/80 |
| 2560 × 1440 | 118.91 ms | 138.86 ms | 19.95 ms | 16.17 ms | 16.45 ms | 0/76 |

At 1440p, the first cold interval still exceeded the budget by 3.28 ms.
The warm maxima describe this run only. The output ran at 60 Hz and cannot verify 120 or 144 Hz.

### Higher virtual refresh rates

Sway reported 120,000 and 144,000 mHz for the two additional headless modes.
Each run used a new private profile, one cold opening and four warm openings.
The baseline is the prepared build above. The comparison changed only the wake deadline during the overlay
from 8 to 4 ms. The final cleanup still requested a wake within 1 ms. The runs used opposite rate orders.
Each row reports warm presentation intervals from Wayland feedback. Late means above 1000 / Hz in milliseconds.

| Size | Hz | 8 ms median / p95 | Late | 4 ms median / p95 | Late |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1280 × 720 | 120 | 8.03 / 8.80 | 10/156 | 8.02 / 8.05 | 0/160 |
| 1280 × 720 | 144 | 6.83 / 8.54 | 67/180 | 6.24 / 7.58 | 39/194 |
| 1920 × 1080 | 120 | 9.09 / 10.37 | 96/135 | 8.86 / 10.51 | 81/136 |
| 1920 × 1080 | 144 | 8.92 / 10.38 | 132/136 | 8.57 / 10.37 | 100/148 |

The shorter deadline reduced the late fraction in each run. At 1080p and 144 Hz, the median time
from request to presentation alone was 7.25 ms. This already exceeds the 6.94 ms budget.
It includes compositor scheduling and is not a GPU timestamp.
Headless modes use a software timer. These results do not measure scanout on a physical monitor.

### Cached monitor mode in Plume

Plume `9171dc7` selected its wake deadline from the cached monitor mode.
The control was Plume `d3e1fc4`, with a fixed 8 ms deadline. Both used Trame `808f915b`.
The private probe recorded 8 ms at 60 Hz, 4 ms at 120 and 144 Hz, and 1 ms on the last frame.
The comparison alternated which binary ran first. Each mode used one cold and four warm openings per binary.
Wayland reported a presentation for each of the 1,979 tracked frames across the 60 openings.

| Size | Hz | Fixed late | Adaptive late | Adaptive warm p95 (ms) | Cold command to snapshot / first effect (ms) |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1280 × 720 | 60 | 0/84 | 0/84 | 16.06 | 100.14 / 116.19 |
| 1280 × 720 | 120 | 12/156 | 0/160 | 8.05 | 75.72 / 84.89 |
| 1280 × 720 | 144 | 66/180 | 33/193 | 7.49 | 72.13 / 81.49 |
| 1920 × 1080 | 60 | 0/80 | 0/80 | 16.06 | 90.14 / 106.18 |
| 1920 × 1080 | 120 | 93/134 | 79/136 | 10.37 | 87.74 / 101.03 |
| 1920 × 1080 | 144 | 129/135 | 97/148 | 10.55 | 75.88 / 89.80 |

The adaptive deadline kept the warm 60 Hz result and met the warm 120 Hz budget at 720p.
Both resolutions exceeded the 144 Hz budget. At 1080p most warm intervals also exceeded the 120 Hz budget.

### Whole-pixel coverage for application shaders

Plume `9171dc7` ran on Trame `808f915b` and `537ca9bb` at 1920 × 1080 on lavapipe.
The latter skips the rectangle distance for sharp whole-pixel draws on the main target.
The comparison with the flag cleared matched all 700,416,000 RGBA bytes across 96 Materialize pairs.
The separate vector noise experiment saved only 0.102 ms on average and was excluded.

The presentation runs reversed the binary order at 144 Hz. All 745 tracked frames received Wayland feedback.
Each row counts intervals from four warm openings. Cold openings are excluded from the interval statistics.

| Hz | Median before → after (ms) | p95 before → after (ms) | Late before → after |
| ---: | ---: | ---: | ---: |
| 120 | 8.94 → 8.05 | 10.38 → 9.36 | 81/137 → 50/146 |
| 144 | 8.46 → 7.65 | 10.30 → 9.39 | 98/148 → 103/160 |

Separate Vulkan timestamp runs summed each frame's segments before taking medians.
The application pass fell from 5.964 to 5.060 ms at 120 Hz and from 5.899 to 4.963 ms at 144 Hz.
Between 24% and 55% progress it still took 5.795 and 5.754 ms respectively.
The 120 Hz median now fits the budget. Neither rate meets the budget throughout the effect.
At 144 Hz the late fraction changed only from 66.2% to 64.4%. These runs do not establish a repeatable reduction at 144 Hz.

### Opaque tints on linear targets

Plume `9171dc7` ran with Trame `537ca9bb` and `9a514a51` on lavapipe at 1920 × 1080.
Both builds used the same adaptive wake deadline. The runs reversed the binary order at 144 Hz.
One cold opening preceded four warm openings per binary and mode. All 774 tracked frames received Wayland feedback.
The table reports warm intervals. A separate Vulkan run measured the median application pass between 24% and 55% of the input fraction.

| Hz | Application pass (ms) | Presentation median (ms) | Presentation p95 (ms) | Late intervals |
| ---: | ---: | ---: | ---: | ---: |
| 120 | 5.820 → 5.316 | 8.056 → 8.037 | 9.455 → 8.865 | 58/146 → 27/151 |
| 144 | 5.763 → 5.274 | 7.703 → 7.367 | 9.351 → 8.906 | 105/160 → 93/166 |

The shader keeps texture filtering. Direct texel reads changed 22 bytes in the first comparison.
The opaque tint path matched all 700,416,000 bytes across 96 RGBA image pairs at scales 1 and 1.25.
The 144 Hz median still exceeds 6.94 ms. Both rates still have late intervals.

### Exact endpoints in the surface shader

On lavapipe at 1920 × 1080, Plume `9171dc7` used Trame `9a514a51` and `94723f6c`.
The previous run placed all 27 late intervals at 120 Hz before 55% of the input fraction.
At 144 Hz, 74 of 93 late intervals fell there. The shader now skips mixing for fully revealed
live pixels and unchanged opaque samples without sheen. The sampler still applies displacement and filtering.
The 96 Materialize pairs and 320 pairs across all five effects matched byte for byte.

Each run used a cold opening and four warm openings. All 807 tracked frames received Wayland feedback.
The binary order was reversed at 144 Hz. GPU timestamps came from separate runs.

| Hz | Warm median (ms) | Warm p95 (ms) | Late intervals | App pass at 24–55% (ms) | App pass at 55–80% (ms) |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 120 | 8.041 → 8.037 | 8.925 → 8.772 | 30/151 → 22/152 | 5.336 → 5.169 | 4.287 → 3.547 |
| 144 | 7.270 → 6.569 | 8.851 → 8.705 | 90/168 → 81/173 | 5.198 → 5.067 | 4.325 → 3.494 |

The medians fit both budgets in this run. At 144 Hz all 48 warm intervals between 24% and 55%
still exceeded 6.94 ms. The largest gain came later, once more pixels were fully revealed.

### Rich text during Materialize

With Plume `9171dc7` on lavapipe at 1920 × 1080, the cost before presentation included
repeated shaping of 30 visible Markdown fragments. Between 24% and 55% of the input fraction,
shaping took a median 0.500 ms per frame at 144 Hz. Drawing those glyphs took 0.100 ms.
The comparison used Trame `94723f6c` and `cf4d215d`. Only the latter keeps ready glyphs across draws.

| Hz | CPU draw at 24–55% (ms) | GPU app pass at 24–55% (ms) | Late at 24–55% | All warm late | Warm p95 (ms) |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 120 | 0.873 → 0.365 | 5.089 → 5.069 | 14/45 → 4/48 | 25/144 → 10/151 | 9.215 → 8.361 |
| 144 | 0.874 → 0.356 | 5.049 → 5.131 | 49/49 → 45/56 | 79/174 → 72/184 | 8.647 → 8.062 |

Separate profiling runs measured the CPU and GPU medians. The gain came from CPU drawing.
The presentation runs reversed binary order at 144 Hz. All 816 tracked frames received feedback.
Each run had one cold and four warm openings. At 144 Hz the central median fell from 7.760 to
7.240 ms, still above 6.944 ms. The full warm median fell from 6.645 to 6.122 ms.

The 23 fixed-clock Plume captures at 1080 × 680 matched byte for byte. At 1920 × 1080 the first
pair of runs differed on frame 0 near the top right. Both builds produced both versions of that
frame on repeat. Frame 7 also varied there on the control repeat. The original control and the
candidate repeat matched across all 23 frames. The left 1800 pixels of both affected frames
matched across all four runs.

### Compose directly on the acquired software swap image

Plume `9171dc7` used Trame `cf4d215d` and `75759404` at 1920 × 1080 on lavapipe.
The earlier 144 Hz profile spent 0.623 ms copying the base and 0.532 ms copying the result to the window.
The new path copies the base to the acquired image and draws the overlay there.
The final stage still transitions the image to the presentation layout.

Wayland returned feedback for all 839 tracked frames. Each binary ran one cold and four warm openings per mode.
The presentation runs reversed binary order at 144 Hz. The central phase covers input fractions [0.24, 0.55).

| Hz | Central median (ms) | Central late | All warm late | Warm p95 (ms) |
| ---: | ---: | ---: | ---: | ---: |
| 120 | 8.037 → 8.018 | 7/48 → 2/49 | 8/152 → 6/151 | 8.363 → 8.154 |
| 144 | 7.269 → 6.839 | 50/54 → 21/56 | 76/180 → 52/188 | 8.228 → 7.741 |

Two separate timestamp runs used opposite binary orders. At 144 Hz, the median final stage fell
from 0.524 to 0.065 ms and from 0.535 to 0.053 ms. Total GPU medians varied: 6.374 → 6.847 ms
and 6.380 → 6.074 ms. The second probe marked the actual destination. All 55 central draws at
144 Hz and all 48 at 120 Hz used the swap image. The final stage saving is not a guaranteed total saving.

External captures from a private Sway output matched at 0%, 40%, 80%, after exit and without the overlay.
At 40% the effect changed 199,452 pixels relative to the no-overlay control.
Vulkan synchronization validation reported no errors. An X11 test also checked capture on the private
image, live input and a second window.

### Markdown layout switch during Materialize

With Trame `75759404` and Plume `9171dc7`, all 52 late warm intervals at 144 Hz
ended before 48% progress. The first 24% accounted for 31/32 late intervals,
the next 24% for 21/43 and the remainder for 0/113. These are elapsed times
between Wayland feedback timestamps on a virtual output, not physical refresh counts.

In a separate GPU profile, 26 of 28 early frames drew the base UI. Its median
cost was 1.232 ms. The Materialize pass took 4.472 ms. Between 32% and 40%,
only 1 of 12 frames drew the base, but Materialize took 5.371 ms.

A damage probe located the moving Markdown layout switch at (1680, 1).
Its first damage rectangle was 96–99 pixels wide and 36 pixels high.
A diagnostic build set the segmented control directly to its target.
Two pairs of runs reversed the order, with four warm openings per binary per run.
Before 24%, base redraws fell from 53/57 to 8/57. Late intervals fell from
53/57 to 14/57 and the pooled median from 7.452 to 6.644 ms.
Between 24% and 48%, late intervals rose from 57/84 to 72/85.
The diagnostic changes the animation and does not isolate a saving in that second phase.
Keep the slide in the product. Measure the cost of replaying the base in a small
damage region separately from the cost of the transition shader.

### Bound the depth clear during partial redraw

Plume `9171dc7` used Trame `75759404` and `796fb431` on lavapipe at 1920 × 1080.
The new Vulkan render area bounds the depth clear by the damaged region.
The Markdown layout switch still slides. Each of five moves damaged one rectangle
of 3,456 to 3,564 pixels. External captures of the source and six switch positions
matched exactly, as did ten comparisons of Materialize and its controls.
Vulkan synchronization validation reported no errors.

Each Wayland run used one cold and four warm openings. The second series reversed
the order of the binaries. All 1,687 tracked frames received presentation feedback.
The table counts warm intervals above the nominal budget on a virtual output.

| Series | Hz | Late before 24% | Late overall | Overall p95 (ms) |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 120 | 2/28 → 0/28 | 4/152 → 1/153 | 8.052 → 8.054 |
| 2 | 120 | 0/28 → 0/28 | 0/152 → 0/152 | 8.053 → 8.048 |
| 1 | 144 | 28/32 → 17/32 | 41/188 → 36/189 | 7.613 → 7.578 |
| 2 | 144 | 27/27 → 23/32 | 80/170 → 40/188 | 9.628 → 7.403 |

The early 144 Hz median fell from 7.207 to 6.977 ms and from 7.482 to 7.046 ms.
Both exceed 6.944 ms. Central intervals varied: 13/56 → 19/57 and 42/48 → 17/56.
Separate GPU profiles measured median early UI time of 1.220 → 0.909 ms at 120 Hz
and 1.472 → 0.942 ms at 144 Hz. At 120 Hz the shader stayed near 4.41 ms.
At 144 Hz it also varied (5.019 → 4.417 ms). The whole gain cannot be attributed
to the depth clear.

### Share Materialize noise coordinates

Trame `796fb431` and `f72b7d28` ran Plume `9171dc7` at 1920 × 1080 on lavapipe.
Of the previous 76 late intervals at 144 Hz, 40 ended before 24% progress and 36 between 24% and 55%.
The shader now shares scaled corner coordinates and tests one interval for fine noise.
All 96 raw frame pairs matched (700,416,000 bytes per set), including fractional scale and translucent input.
Ten external capture comparisons also matched. Vulkan synchronization validation reported no errors.

Separate timestamp runs measured the median application pass between 24% and 55%.
At 144 Hz the two pairs took 5.146 → 5.052 ms and 5.117 → 5.026 ms.
At 120 Hz they took 5.087 → 5.092 ms and 5.121 → 5.125 ms.

Each presentation run had one cold and four warm openings. Binary order alternated.
All 2,639 tracked frames received feedback. The table counts warm intervals over budget.

| Hz | Pair | Before | After | Before p95 (ms) | After p95 (ms) |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 120 | 1 | 0/153 | 0/152 | 8.048 | 8.056 |
| 120 | 2 | 0/152 | 0/152 | 8.062 | 8.052 |
| 144 | 1 | 42/189 | 33/190 | 7.501 | 7.463 |
| 144 | 2 | 35/189 | 51/176 | 7.400 | 11.147 |
| 144 | 3 | 37/189 | 35/189 | 7.393 | 7.605 |
| 144 | 4 | 35/188 | 30/189 | 7.527 | 7.328 |

In pair 2, one candidate opening accounted for all 13 warm intervals above 9 ms.
Both the time before the request and the time to presentation increased. The cause is unknown.
The two additional 144 Hz pairs retain that opening in the overall comparison.
The central pass cost fell, but the overall late rate did not improve (149/755 → 149/744).

### A burst of long intervals at 144 Hz

Plume `9171dc7` with Trame `f72b7d28` on lavapipe exceeded 6.944 ms in 149 of 744
warm intervals. All 13 intervals above 9 ms were consecutive in opening 4 of the second run.
They covered 161.252 ms from 27.2% to 74.6% progress. They accounted for 70.974 of
120.218 ms above budget (59%). The other 136 late intervals had a median of 7.237 ms.

For each long interval, compare the other 15 warm openings within 0.013 of its fraction.
The median ratio to these local medians was 1.96 before the presentation request and
2.03 from request to feedback. The latter includes more than GPU execution.
The original runs lack CPU frequency and scheduler traces. The cause remains unknown.

Four more runs used the identical binary and private 1920 × 1080 Wayland output.
An external process sampled the main thread's scheduler counters, CPU pressure, four
core frequencies, package temperature and thermal throttle counters at roughly 2 ms intervals.
Wayland returned all 942 tracked frames. Each run had one cold and four warm openings.

| Progress | Original late | With observer late | With observer median (ms) |
| ---: | ---: | ---: | ---: |
| Below 24% | 78/128 | 76/128 | 6.998 |
| 24% to below 55% | 63/228 | 64/235 | 6.748 |
| From 55% | 8/388 | 0/393 | 6.022 |

No new warm interval exceeded 7.899 ms. The package reached 73 °C during warm intervals.
The package throttle counters did not increase. The largest sampled main-thread run queue
wait delta per interval was 0.026 ms or less. These observations apply only to the new runs.
The repeatable cost is concentrated in the first 55%, especially the switch animation.

### Direct linear samples during Materialize

Plume `9171dc7` used Trame `f72b7d28` and `7ca2f281` on lavapipe at 1920 × 1080.
An opaque outgoing sample in linear light needs no colour conversion when both reveal and sheen are zero.
Keep the filtered sample, including displacement. The sRGB path uses the normal mix and conversion.

A separate probe joined damage rectangles to GPU segments by frame. The rows below include
only frames with one damaged rectangle, the Markdown switch at (1680, 1), 96–99 by 36 pixels.
Each cost is a median in milliseconds. These runs identify the work, not presentation deadlines.

| Progress | Frames | Switch redraw | Base copy | Overlay |
| --- | ---: | ---: | ---: | ---: |
| Below 24% | 23 → 24 | 1.115 → 1.024 | 0.664 → 0.664 | 4.790 → 4.032 |
| 24% to below 55% | 12 → 12 | 1.037 → 0.971 | 0.697 → 0.653 | 5.367 → 4.902 |

Two independent 144 Hz timestamp pairs measured the application pass across all warm frames.
Before 24%, it took 4.385 → 3.687 ms and 4.418 → 3.688 ms.
Between 24% and 55%, it took 5.034 → 4.548 ms and 5.064 → 4.569 ms.

Wayland returned all 1,723 tracked frames in the presentation runs. Each run had one cold and
four warm openings. The second pair reversed the order. The table counts warm intervals.

| Hz | Pair | Late | Late at 24–55% | p95 (ms) |
| ---: | ---: | ---: | ---: | ---: |
| 120 | 1 | 0/152 → 0/152 | 0/48 → 0/52 | 8.067 → 8.047 |
| 120 | 2 | 0/152 → 0/152 | 0/50 → 0/50 | 8.049 → 8.046 |
| 144 | 1 | 32/192 → 6/198 | 14/60 → 4/63 | 7.372 → 6.761 |
| 144 | 2 | 32/188 → 11/196 | 14/57 → 6/62 | 7.569 → 6.956 |

Of 17 remaining late intervals at 144 Hz, seven ended before 24%, two at 24–32% and eight at 40–48%.
The maximum was 7.475 ms. The second p95 still exceeded 6.944 ms.
All 96 Materialize pairs and 320 pairs per blend space across five effects matched byte for byte.
Ten Wayland capture comparisons matched. Vulkan synchronization validation reported no errors.

### Skip translucent instances outside a single damage rectangle

In the previous 144 Hz runs, eight of the 17 late intervals ended between 40% and 48%
progress, one per warm opening. The timestamp probe found one last move of the Markdown
switch in that range. The probe and the presentation runs used separate openings.
An instance trace showed two batches with 468 glyphs and three shapes below the damaged title bar.
A scissor stops fragment writes but still submits the glyphs.

Trame `24b0a03a` filters immediate translucent instances while building the software Vulkan
depth plan. Compare with `7ca2f281` using Plume `9171dc7` at 1920 × 1080 on lavapipe.
In both profile pairs, the final move damaged (1680, 1) to (1779, 37) once per opening.
Across eight such frames per revision, median CPU draw time fell from 0.403 to 0.369 ms
and the GPU base pass from 0.965 to 0.820 ms. The overlay took 4.624 and 4.591 ms.
Other single-rectangle switch redraws also cost less: before 24%, the median base pass
fell from 0.947 to 0.788 ms. The animation kept its positions and timing rule.

The presentation runs reversed order in the second pair. All 1,751 tracked frames
received feedback. Each run had one cold and four warm openings.

| Hz | Pair | Warm late | Warm p95 (ms) |
| ---: | ---: | ---: | ---: |
| 120 | 1 | 0/152 → 0/152 | 8.056 → 8.049 |
| 120 | 2 | 0/152 → 0/152 | 8.060 → 8.051 |
| 144 | 1 | 5/199 → 5/200 | 6.758 → 6.666 |
| 144 | 2 | 6/198 → 6/199 | 6.871 → 6.743 |

The 144 Hz late count stayed at 11. Between 40% and 48% it fell from eight to six.
One candidate interval ended before 24% and four between 30% and 32%.
Seven selector captures and ten transition captures matched their references.
Vulkan synchronization validation reported no errors.

### Live linear Materialize from 30% to 48%

Compare Trame `24b0a03a` with `ee266a80` in Plume `9171dc7` on a private Sway output
at 1920 × 1080, scale 1, with 16 lavapipe workers. The prior campaign had ten of
eleven late intervals in this range. Its last switch move took 0.820 ms to redraw,
0.618 ms to copy and 4.591 ms to overlay. The new path uses the original filtered UV
and fades toward transparent black without checking for channel separation.

GPU timestamps and damage rectangles came from separate runs from presentation feedback.
The table gives median overlay times in milliseconds at 144 Hz across two profile pairs.
A switch redraw had one rectangle at (1680, 1), 98 or 99 pixels wide and 36 high.

| Progress | Switch redraw | Samples | Overlay (ms) |
| --- | --- | ---: | ---: |
| 30% to below 40% | No | 33 → 33 | 4.639 → 4.685 |
| 30% to below 40% | Yes | 7 → 6 | 4.345 → 4.320 |
| 40% to below 48% | No | 18 → 23 | 4.837 → 4.716 |
| 40% to below 48% | Yes | 7 → 7 | 4.585 → 4.514 |

Wayland confirmed all 1,749 tracked frames. Each run had one cold and four warm openings.
The second pair reversed the order. The counts below exclude the cold openings.

| Hz | Pair | Late | Warm p95 (ms) |
| ---: | ---: | ---: | ---: |
| 120 | 1 | 0/152 → 0/152 | 8.056 → 8.052 |
| 120 | 2 | 0/153 → 0/152 | 8.049 → 8.052 |
| 144 | 1 | 3/199 → 4/199 | 6.787 → 6.762 |
| 144 | 2 | 3/198 → 2/199 | 6.699 → 6.779 |

At 144 Hz, five late intervals ended in the target range before the change and four after.
The other two candidate misses ended at 7.3% and 8.1%. The maximum fell from 7.532 to
7.118 ms. The total stayed at six. The previous eleven misses are not a paired baseline.
The data show a smaller overlay cost near the last switch move, not a consistent cadence gain.

All 96 Materialize image pairs and 320 pairs per blend space across five effects matched
byte for byte. Ten Wayland captures matched. Vulkan synchronization validation was clean.

### Disjoint damage during Materialize

With Trame `ee266a80`, the prior six 144 Hz misses ended at 7.3%, 8.1%, 30.7%,
40.8%, 42.4% and 45.5%. Separate GPU profiles showed three damage rectangles at
7–9% in all eight warm openings. Redrawing them cost 1.606 ms. A switch-only
redraw at 40–48% cost 0.810 ms. The two early misses spent 0.873 and 0.907 ms
before the presentation request and 6.227 and 6.079 ms from request to feedback.

## Nova over a live frame

Run the command above with `-only:nova_overlay -scale:1 -frames:32` and
`LP_NUM_THREADS=16`. These runs used Tower captures, Mesa llvmpipe (LLVM 21.1.8)
and the release benchmark. The live frame is a texture drawn before the outgoing
overlay. The CPU times include waits. Vulkan timestamps measure the software
renderer, not display intervals or hardware throughput.

Compare eight bands against a full rectangle at revision `81fa9704` with the
same benchmark driver. Run bands, full, full, bands. Each cell gives two
medians in milliseconds. The last column counts GPU samples above 16.67 ms.

| Pixels | CPU bands | GPU bands | GPU full | Over budget, bands / full (64 each) |
| --- | --- | --- | --- | --- |
| 1280 × 720 | 5.873, 7.283 | 5.384, 6.859 | 5.948, 6.030 | 0 / 0 |
| 1920 × 1080 | 15.460, 13.690 | 15.054, 12.049 | 14.633, 14.889 | 16 / 24 |
| 2560 × 1440 | 22.237, 23.082 | 21.424, 22.799 | 23.850, 23.897 | 47 / 64 |

The 720p runs show no consistent gain. At 1440p both medians improve, but
neither meets the 60 Hz budget. The surface tests compare the clipped and
full frames byte for byte at five phases and three origins.

## Rotating the shadow samples

The two shadows on the Plume mode selector use 16 angular samples per corner.
Advance the sample direction by a fixed angle instead of evaluating sine and
cosine for each point. On llvmpipe with two workers the isolated median fell
from 1.190 to 1.084 ms over 64 frames per build. The selector pixels match.
One pixel in a matrix of 36 shadows changed by one level out of 255.

For the whole application, use Trame `5003086c`, Plume `4a54c20`, 16 workers,
1920 × 1080 at 187.5%, and a 144 Hz virtual Wayland output. Run rotation,
baseline, baseline, rotation twice. Each run has four warm openings.

| Variant | Median interval | 95th percentile | Intervals above 6.94 ms |
| --- | --- | --- | --- |
| Baseline | 6.036 ms | 7.579 ms | 146/763 |
| Rotation | 6.040 ms | 7.577 ms | 141/760 |

Separate GPU profiles put first-quarter base medians at 1.641 and 1.536 ms
before rotation, 1.438 and 1.460 ms after. The isolated reduction does not
establish an improvement in presentation cadence.

The first candidate, `78abdc7a`, filtered opaque and translucent quads even with
one scissor. In four pairs, early misses at 144 Hz fell from eight to zero but
total misses rose from 18/791 to 24/792. Trame `4c8a9b09` now filters opaque
quads only with multiple scissors. A quad between separate rectangles incurs
no vertex work. The planner still consumes its original depth rank.

Compare `ee266a80` directly with `4c8a9b09` using Plume `9171dc7`, 1920 × 1080,
scale 1 on private Sway with 16 lavapipe workers. Two 144 Hz timestamp pairs
gave the following median times in milliseconds, eight redraws per revision per row.

| Progress | Rectangles | Base | Copy | Overlay | GPU total |
| --- | ---: | ---: | ---: | ---: | ---: |
| 7–9% | 3 | 1.661 → 1.013 | 0.641 → 0.645 | 3.775 → 3.753 | 6.148 → 5.490 |
| 40–48% | 1 | 0.830 → 0.813 | 0.628 → 0.622 | 4.473 → 4.492 | 6.032 → 5.975 |

Wayland confirmed 2,515 tracked frames in separate presentation runs. Each run
included one cold and four warm openings. The second pair reversed the order.

| Hz | Pair | Warm late | Warm p95 (ms) |
| ---: | ---: | ---: | ---: |
| 144 | 1 | 4/198 → 2/200 | 6.819 → 6.612 |
| 144 | 2 | 4/198 → 2/198 | 6.730 → 6.710 |
| 120 | 1 | 0/152 → 0/153 | 8.057 → 8.049 |
| 120 | 2 | 0/153 → 2/153 | 8.050 → 8.113 |

At 144 Hz both revisions missed four intervals at 40–48%. All other candidate
intervals met budget. At 120 Hz both candidate misses came from the same opening,
at 30.1% and 43.0% (8.801 and 9.055 ms). Two more pairs at 120 Hz produced
0/305 → 0/306. Including the original runs gives 0/610 → 2/612.

The three-rectangle test compared a partial frame against a full redraw byte for byte.
Seven switch captures and ten transition captures matched the baseline. Vulkan
synchronization validation reported no errors.

### Earlier Materialize dispatch: rejected after presentation tests

The previous four late 144 Hz intervals at 42–47% spent 0.607–0.945 ms longer
from request to presentation than nearby intervals in the same opening. The two
120 Hz misses at 30.1% and 43.0% added 0.715 and 0.866 ms in that segment.
For each interval, compare with the median within seven percentage points on
either side, excluding the interval itself. This segment includes presentation
and does not measure GPU execution alone.

Trame `0858d9a4` selected live linear Materialize before setting up other effects.
Compared with `4c8a9b09`, the median overlay cost on the last switch move fell
from 4.459 to 4.210 ms at 144 Hz and from 4.501 to 4.178 ms at 120 Hz.
Each median covers eight warm redraws at 40–48% in separate timestamp runs.

Four pairs per rate alternated order on private Sway with Plume `9171dc7`,
1920 × 1080 at scale 1, using 16 lavapipe workers. Wayland returned all 3,494
tracked frames. Counts exclude one cold opening per run and include four warm ones.

| Hz | Late intervals by pair, reference → candidate | Total |
| ---: | --- | ---: |
| 120 | 0 → 0, 0 → 0, 0 → 0, 0 → 0 | 0/608 → 0/610 |
| 144 | 2 → 25, 2 → 10, 3 → 5, 2 → 5 | 9/798 → 45/782 |

At 144 Hz the candidate missed more intervals in every pair. At 40–48% alone,
the late count rose from six to nine. The first candidate run also had 21
consecutive misses in one opening. The prior 120 Hz misses did not recur.

A separate 144 Hz probe recorded the frame slot state for each interval.
After eight consecutive waits the loose grid switches to a full refresh period.
The reference spent 2/198 intervals on this stricter grid and missed 1/198 overall.
The candidate spent 43/195 there and missed 14/195 overall, 12 after escalation.
The association does not establish the cause of the earlier long burst.
Keep the cap: it limits frame production when the compositor accepts frames early.

All 736 raw image pairs and ten Wayland comparisons matched. Revert `969623d4`
restored the reference source and shader binaries because presentation regressed.

### Glyph damage and presentation variance

Plume `511fa5f` ran on a 1920 × 1080 headless Wayland output at scale 1 with
16 software Vulkan workers. Each run opened the page once cold and four times warm.
The table counts warm presentation intervals over one refresh period. It excludes
the first interval of each opening. The percentiles and maxima are in milliseconds.

| Trame | Hz | Late / warm | p95 | Maximum |
| --- | ---: | ---: | ---: | ---: |
| `36d1937c` | 60 | 0/80 | 16.064 | 16.101 |
| `36d1937c` | 120 | 0/153 | 8.045 | 8.061 |
| `36d1937c` | 144 | 6/198 | 6.836 | 11.299 |
| `36d1937c` | 144 | 2/198 | 6.640 | 7.201 |

For the longest interval, 10.189 ms elapsed between the presentation request
and the compositor timestamp. This interval includes driver and compositor work.
It does not measure glyph rendering in isolation.

The next trial compared the same reference with `08256070`. That revision skipped
untransformed Slug glyphs outside the damage margin. Discard the first four runs:
another test suite ran at the same time. The repeat used the following order.

| 144 Hz | Late / warm | p95 | Maximum |
| --- | ---: | ---: | ---: |
| Candidate | 22/192 | 7.878 | 9.557 |
| Reference | 33/179 | 9.605 | 17.765 |
| Reference | 7/196 | 6.805 | 7.857 |
| Candidate | 47/183 | 7.790 | 12.625 |

Each frame had one presentation report. The direction of the difference reversed
in the second pair. The reference itself varied from 7 to 33 late intervals.
Revert `f8b1029b` keeps the conservative glyph bounds. These results do not
establish a sustained 144 Hz rate or predict hardware GPU performance.

### Markdown mode switch during Materialize

With Plume `4a54c20` and Trame `0b50744d`, the trackless icon switch increased late
intervals at 1920 × 1080 and 144 Hz on software Vulkan. The reference pair from
Plume `511fa5f` and Trame `36d1937c` missed 8/397. The new pair missed 57/377.
Each run used a fresh profile and four warm transitions after one cold transition.

On the new pair, 189 warm samples with Vulkan timing had complete segments.
The median and p95 were 0.408 and 0.626 ms for the UI, 0.366 and 0.567 ms for
CPU drawing, and 4.810 and 5.462 ms for the sum of GPU segments per sample.
Presentation runs had no GPU timing queries.

The following trials changed one part of the new pair at a time. Each order was
candidate, reference, reference, candidate. The reference kept the trackless switch.

| Candidate | Candidate late / warm | Reference late / warm |
| --- | ---: | ---: |
| Snap the final half pixel | 54/376 | 56/378 |
| Round the moving highlight | 57/378 | 57/377 |
| Restore the old Plume switch | 7/392 | 64/376 |
| Keep the machined key in the shared icon control | 4/392 | 61/373 |

Keep the shared control with the machined key. It retains the slide, accessible names,
tooltips and keyboard handling. The other finishes keep the trackless highlight.
The first two trials do not support attributing the regression to the subpixel tail alone.

### Rounded compositor intervals at 1280 × 720

Plume `4a54c20` used software Vulkan with 16 workers on a private Sway output at scale 1.
The output advertised 144 Hz. The presentation timestamps often advanced by 6.03 ms.
The feedback reported neither a refresh counter nor a refresh period. Count an interval
above 1000/144 ms as over budget. These timestamps cannot count physical refreshes.

With Trame `ec1126c0`, eight short waits could switch the 6.25 ms safety grid to
6.94 ms. A separate probe counted 27, 27, 28 and 28 frames on the strict grid across
four warm opens. With fresh feedback for rounded ticks, those counts were all zero.
The slot deadlines still apply. Explicit limits and variable refresh keep their own rules.

The comparison used a fresh profile for each run, one cold open and four warm opens.
Only the frame slot and pacer changes differed between executables. The timed runs
did not collect Vulkan queries or log the slot state.

| Order at 144 Hz | Over budget / warm intervals | p95 (ms) | Maximum (ms) |
| --- | ---: | ---: | ---: |
| Candidate | 8/203 | 6.922 | 8.070 |
| Reference | 39/196 | 7.567 | 8.011 |
| Reference | 39/196 | 7.468 | 7.981 |
| Candidate | 12/203 | 7.094 | 8.009 |

At 1920 × 1080 the candidate exceeded the budget on 0/80 warm intervals at 60 Hz,
0/152 at 120 Hz and 3/394 at 144 Hz. The first cold interval reached 11.33 ms at 144 Hz.
All 1,774 presentation requests across the eight runs had exactly one positive reply.
The result does not establish a hardware GPU or native Windows frame rate.

### Fractional scale at 144 Hz

Plume `4a54c20` with Trame `191b01b9` ran on the same headless Sway setup.
The fractional runs used two passes in reverse order. Each run opened a new profile
and measured four warm transitions after one cold transition. The 100% rows reuse
the candidate runs above. The budget is 1000/144 ms per presentation interval.

| Output | Scale | Logical size | Warm intervals over budget |
| --- | ---: | --- | ---: |
| 1280 × 720 | 100% | 1280 × 720 | 20/406 |
| 1280 × 720 | 125% | 1024 × 576 | 26/406 |
| 1280 × 720 | 187.5% | 682 × 384 | 1/422 |
| 1920 × 1080 | 100% | 1920 × 1080 | 3/394 |
| 1920 × 1080 | 125% | 1536 × 864 | 14/392 |
| 1920 × 1080 | 187.5% | 1024 × 576 | 68/383 |

All 1,989 fractional presentation requests had one positive reply each. Separate
Wayland traces confirmed the scale, viewport destination and Vulkan buffer size.
At 720p and 187.5%, rounding 682 × 1.875 gives a 1279-pixel buffer, not 1280.
The other buffers matched the output. The first cold interval reached 12.84 ms at
1080p and 125%. Do not infer dropped physical refreshes from these intervals.

At 720p and 125%, all 26 late intervals ended in the middle half of the effect.
The median time before the request was 4.61 ms on those intervals. At 1080p and
187.5%, 63 of 68 ended in the first half. The median time after the request
was 6.47 ms on late intervals. This includes rendering and compositor time.

Separate Vulkan queries at 1080p put the first quarter's median base pass at
1.13 ms at 125% and 1.53 ms at 187.5%. The overlay took 3.75 and 3.62 ms.
A separate slot probe at 187.5% found 34/192 late intervals at 1080p without
strict slots. At 720p it found 9/207, all on strict slots. The 1/422 result
does not guarantee repeatable timing. Keep the probes separate from the timed runs.

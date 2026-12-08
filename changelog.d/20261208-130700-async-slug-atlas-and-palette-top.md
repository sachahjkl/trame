type: Fixed

**Command palette vertical positioning and 2x HiDPI cold-start stutter.** Typed `PALETTE_TOP` as `f32(0.12)` so `View_Options.top` (`Maybe(f32)`) places the command palette at 12% of the window height instead of clamping to the top edge over the title bar. Also offloaded Slug glyph atlas rasterization (`src/font/slug_atlas.fm`) to a lock-free background worker thread with `font.slug_atlas_wait`, eliminating the 50 ms cold-start frame stalls on 2x HiDPI displays (`cpu_max` 53.8 ms → 3.0 ms).

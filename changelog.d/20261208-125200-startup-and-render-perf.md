type: Changed

**Faster Windows startup and dense-UI CPU rendering.** Cached the Direct3D 12 SM 6.9 probe by adapter and driver version (`probe_v1.cache`) and skipped `backend_choose` on single-backend builds so warm Windows launches no longer block the UI thread for 400-600 ms before `cpu_first` opens the window. Also added scroll-clipped child culling in `ui.draw_tree`, per-box shaped glyph caching, per-frame `glyph_texture` verification, `build_box` base-color caching, and pointer-based `depth_plan_build` (cutting `dense_app` 1080p CPU frame time from 5.40 ms to 3.82 ms, 262 Hz).

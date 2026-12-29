type: Added

**Prepare large Mac images on a worker.** `render.metal_prepare_rgba` converts decoded pixels for Metal. `render.metal_kept_texture` shares those pixels on the first draw without copying the image.

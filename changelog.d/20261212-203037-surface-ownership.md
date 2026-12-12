type: Changed

**Formula checks ownership of local rendering surfaces.** Pass a surface by address. After `render.surface_init` succeeds, release it with `render.surface_destroy` before leaving the scope or reusing the surface.

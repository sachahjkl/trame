# File thumbnails on macOS

Call `desktop.thumbnail` on a worker with the absolute path of a regular file. Trame gives Quick Look only that file's local URL.
It does not open a preview window or request an icon. It rejects a symbolic link as the selected file.

On success, the caller owns straight RGBA8 pixels in top-to-bottom row order. The thumbnail preserves the image proportions up to pixel rounding.
The longer side is at most the requested size or 2,048 pixels, whichever is smaller. Trame does not enlarge a smaller image.
Release the pixels with `desktop.thumbnail_destroy` and the allocator used for the request.

Trame waits up to three seconds for Quick Look. If that time expires, Trame requests cancellation and returns no thumbnail.
A late result cannot change that answer. Failures do not report a missing MIME decoder.

**Cache only:** Quick Look's public API does not expose a cache-only query or a cache write operation.
`desktop.thumbnail_cached` and `desktop.thumbnail_store` return `false` on macOS. Neither asks Quick Look to generate a thumbnail.

The `darwin_thumbnail_` tests in `src/desktop` use temporary files, in-memory images and synthetic completions.
They cover pixel order, alpha, cache-only behavior, cancellation and late completion without starting Quick Look generation.

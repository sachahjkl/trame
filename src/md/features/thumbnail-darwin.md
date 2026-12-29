# Quick Look thumbnails on macOS

Use the existing `desktop.thumbnail` call on the worker that serves the file browser. Give Quick Look one local URL for the selected regular file.
Reject relative paths, directories and symbolic links as file inputs. Do not scan adjacent files, download URLs or open a preview window.

Ask for a thumbnail without an icon or decoration. Use scale 1 so the requested side is in pixels, and bound the output allocation.
Copy the result into the caller's allocator as straight RGBA8, with the top row first. Keep its proportions and do not enlarge it.

Avoid waiting on Quick Look after the deadline. Close the result slot before cancelling the native request.
A copied native completion owns its own reference to the result slot. It can arrive after the caller returns.
Retain only the image that the worker can consume. The callback never sees the caller's allocator or stack.

Quick Look has no public cache-only lookup or manual cache-write API. Return false for either operation without starting generation.
Do not treat a timeout or Quick Look failure as evidence that the file's decoder is missing.

Test request parameters with a synthetic completion and pixels drawn from in-memory data. Test cancellation followed by a late completion without invoking Quick Look generation.

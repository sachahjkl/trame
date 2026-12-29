# Vision text recognition on macOS

Cliché already sends image pixels to `trame:ocr` on a worker. Use that same call on macOS 13 and later.
Load the system Vision framework on demand. A program that never requests OCR needs no Vision linker flag or startup step.
Run the request synchronously on the calling worker. It needs no AppKit event loop, screen capture permission, file or network access.

Submit the shared prepared grayscale image to Vision. Keep its storage alive until the request and its autorelease pool are gone.
Copy text before releasing Vision results. Map Vision's bottom-left normalized rectangles to top-left prepared pixels.
Use the shared code to undo preparation scaling and order the lines. Use Foundation word ranges in UTF-16 for Vision's word boxes.

List the languages supported by the same Vision request used for recognition. Use all supported explicit choices in order.
If the caller gives no choice, use supported preferred macOS languages, with English and then the first supported language as fallbacks.
Distinguish unavailable Vision, unsupported languages and request failure through the existing errors. An empty result is a success.

Test the public calls on a worker with synthetic images. Check that returned strings and rectangles survive the Vision autorelease pool.
Do not capture, store or log the person's pictures or recognized text.

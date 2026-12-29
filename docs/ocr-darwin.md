# Text recognition on macOS

On macOS 13 and later, `trame:ocr` reads RGBA or BGRA pixels with Apple Vision. Use the existing [OCR API](ocr.md).
Call `available`, `languages` and `recognize` on a worker. Vision loads on the first OCR call. No language pack or Vision linker flag is required.

`languages` reports the language tags supported by the active Vision request. Free each tag and the slice with the allocator passed to `languages`.
If you specify tags, Vision uses the supported choices in the order given. If none match, `recognize` returns `.No_Language`.
If you omit the tags, the request uses the supported preferred languages from macOS. If none match, it uses English or the first supported language.
`Result.language` lists the selected tags joined with `+`.

Vision processes only the supplied pixels, on the Mac. OCR does not ask for capture permission, use the network, write images or log recognized text.
The caller keeps the pixel slice alive until `recognize` returns. It owns the result and releases it with `result_destroy`.
Line and word rectangles use the top-left origin of the original image. If Vision cannot locate a word, its text remains in the line.

If Vision cannot load, `recognize` returns `.No_Engine`. If Vision cannot complete the request, it returns `.Failed`.
A picture with no text returns an empty result and `.None`.

## Checks

Run the `darwin_ocr_` tests in `src/ocr` on Apple Silicon. They draw text with Core Text in memory and run Vision on a worker.
They check reading order, word coordinates, language selection, a blank image and invalid input. They need no window or capture permission.

```sh
mkdir -p build
formula build --test --target darwin --emit obj --collection trame=src --collection vendor=vendor src/ocr -o build/ocr-tests.o
clang -arch arm64 build/ocr-tests.o -framework Foundation -framework CoreFoundation -framework CoreGraphics -framework CoreText -lobjc -o build/ocr-tests
FORMULA_TEST_FILTER=darwin_ocr_ ./build/ocr-tests
```

# gpu_frame

Pictures of the screen that stay on the graphics card, between `trame:capture` and `trame:h264`. A program does not call it: it
opens its stream with `encode` and passes `f.gpu` ([capture.md](capture.md#streams), [h264.md](h264.md)). What it needs:
Linux, NVIDIA's driver, `libvulkan.so.1`, and a compositor that takes dmabufs. Nothing is opened before a stream asks.

| Call | What it does |
|---|---|
| `device_open(drm_device, fault)` | a recording's hold of the card of that dev_t (0: the machine's only one) when an encoder reads from it; `device_retain`, `device_release` count its users; `same_card` compares two. The card itself stays open for the process |
| `pool_make(d, w, h, fourcc, modifiers)`, `pool_free` | three images, each a dmabuf (`Image.fd`, `modifier`, `offset`, `stride`), in a layout of the list |
| `image_prepare` | the image filled with a random colour and alpha, before the compositor gets it |
| `image_wait` | the kernel's fences on the dmabuf waited for, bounded |
| `target_make(d, w, h)`, `target_free` | an NV12 buffer, its memory exported (`fd`, `bytes`, `pitch`, `rows`) |
| `target_convert(t, view)` | a part of an image, upright, to NV12 (BT.709, limited range: `h264.to_nv12`'s bytes); `.Unfinished`: a part of it still is what it was filled with |
| `refuse(image)`, `refused(pool)` | the encoder tells the stream that the card does not work; any thread |
| `unfinished(image)`, `finished(image)`, `again_take(pool)` | a frame dropped and asked again; `UNFINISHED_MAX` in a row leave the card |
| `view_map`, `modifiers_common`, `image_device` | pure parts, for the two users and the tests |
| `image_write`, `target_read`, `device_busy` | the compositor's and the encoder's part, for the tests |

`Fault` makes one step fail (`Stream_Options.gpu_fault`), for a test of what comes after it.

The shader is `nv12.comp`; after a change, `./build/trame gpu_frame_shader` writes `nv12.spv`.

`systemd-run --user --scope -q -p MemoryMax=6G -p MemorySwapMax=0 env GPU_FRAME_LIVE=1 GPU_FRAME_BIN=<folder> ./build/run_tests gpu_frame`
runs the tests that need the card and a headless sway; the folder holds `tests/gpu_frame/numbers` built, and ffmpeg is on
the PATH. Live tests refuse to start without a cgroup memory bound (<= 8 GiB), and each headless sway runs in its own 2 GiB
scope and process tree.
`systemd-run --user --scope -q -p MemoryMax=6G -p MemorySwapMax=0 env GPU_FRAME_LIVE=1 ./build/run_tests h264_pkg`
checks the driver's structures.

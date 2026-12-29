# H.264 with VideoToolbox

On macOS 13 and later, `trame:h264` uses VideoToolbox to encode BGRA or RGBA frames. It needs no extra encoder or capture permission.

Call `available`, `open`, `encode`, `flush` and `close` on the recording worker. Keep each encoder on one worker.
`.Auto` tries `.Video_Toolbox_Hardware` first and then `.Video_Toolbox_Software`. Use `.Hardware` or `.Software` to require one type.

- Set `bitrate` to the target average bitrate, in bits per second. It must fit in a signed 32-bit integer.
  If it is zero, VideoToolbox uses about 0.1 bit per pixel per frame, with a minimum of 100 kbit/s. This backend does not use `qp`.
- Give `encode` CPU pixels with the source width, height and stride. The encoder converts them to BT.709 limited-range NV12.
  If a side is odd, the encoder repeats the last column or row. Use the original dimensions for the MP4 track.
- Write the Annex B packets to [`trame:mux`](mux.md). Each packet retains the timestamp given to `encode`. Each IDR carries SPS and PPS.
  VideoToolbox completes one frame per `encode` call. Call `flush` at the end and check its result before finalizing the MP4.

`.Unavailable` means the requested encoder type is absent or busy. `.Bad_Size` and `.Bad_Frame` indicate invalid input.
`.Failed` means setup or encoding failed. A dropped VideoToolbox frame is a failure. The worker log identifies the failing operation and any native status.

The `darwin_h264_` tests use generated pixels and check a fragmented MP4, including its final fragment.

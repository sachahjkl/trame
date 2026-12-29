# H.264 on macOS

Cliché already sends captured pixels to a recording worker. Keep the existing H.264 API and MP4 muxer. VideoToolbox supplies the encoder on macOS 13 and later.

Automatic selection tries hardware first, then software. An explicit preference never uses the other type. Use average bitrate because H.264 constant QP is not portable across the macOS 13 encoders.

Reuse Trame's BT.709 NV12 conversion so BGRA and RGBA produce the same colours. Take the pixel buffer from the compression session's pool. Preserve odd dimensions at the API boundary and pad the NV12 planes to even dimensions.

Keep one frame in flight. The native callback retains the compressed sample, and the worker takes it after VideoToolbox completes that frame. This bounds the callback state and keeps allocation with the caller's allocator on the worker. Use a frame counter for the native clock and preserve the caller's timestamp in the packet.

Disable frame reordering for the MP4 muxer. Use actual IDR NAL units to identify keyframes. Copy the format description's SPS and PPS into every IDR access unit after converting the native length prefixes to Annex B. Treat a dropped frame or malformed sample as a recording error.

Test with generated pixels. Send the packets to the same fragmented MP4 muxer used by Cliché, including the final frame and odd dimensions. The tests need no screen capture permission.

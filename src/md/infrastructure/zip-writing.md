# ZIP writing

The caller selects the compression policy for each file. A mixed archive can store files that the caller knows are already compressed.
Those files bypass Deflate and its temporary buffer. The default still tries Deflate on non-empty files and keeps the result only if it saves space.

Both policies share the same writer path for CRC-32, permissions and offsets. The policy changes only the compression method and the bytes written as file data.

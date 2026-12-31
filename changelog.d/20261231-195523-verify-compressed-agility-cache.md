type: Fixed

**Agility SDK cache**: `trame fetch_d3d12` checks that the compressed runtime matches the pinned DLL.
It repairs a damaged compressed file without downloading the SDK again when the raw cache is intact.

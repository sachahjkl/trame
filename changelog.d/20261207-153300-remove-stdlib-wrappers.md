type: Removed

**Remove redundant `trame:utf8`, `trame:ascii`, and `trame:json` wrappers in favor of Formula v0.11.0 stdlib.** Upgrade the pinned Formula compiler to `v0.11.0` and migrate all toolkit modules, tools, and tests to `std:text/utf8`, `std:text/ascii`, `std:encoding/json`, `std:crypto/*`, `std:hash/blake3`, `std:compress/*`, `std:media/image/*`, and allocator-based `std:lang/*`.

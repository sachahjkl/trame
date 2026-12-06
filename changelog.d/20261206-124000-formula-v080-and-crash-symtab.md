type: Changed

**Formula 0.8.0 compiler and crash symbolization.** Upgrade the pinned Formula compiler to `v0.8.0` (segregated slab heap allocator, thread-local `context.temp_allocator`, 1.14x `clang -O2` SSA release codegen, and deterministic multi-threaded compilation) and migrate all Trame modules, tools, examples, and tests to Formula 0.8.0 standard library APIs and `{}` format templates; add PE COFF symbol-table fallback for Windows crash reports and fix Wayland cursor frame-time units and cursor image resampling.

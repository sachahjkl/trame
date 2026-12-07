type: Added

**Atomic unique file creation in `trame:fsx`.** Added `fsx.create_unique` and `fsx.write_unique` to create files under the next free numbered name (`name`, `stem (2)ext`, …) in one atomic step (`O_EXCL` / `CREATE_NEW`).

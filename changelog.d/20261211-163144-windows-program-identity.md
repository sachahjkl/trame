type: Changed

**`trame:toolbox` Windows resources via `pe.Program_Identity`**: Windows builds now embed application icons, version information, and manifests directly through `formula build` identity flags and `std:binary/pe` (`toolbox.Windows_Identity`, `toolbox.windows_identity`, `toolbox.project_program_identity`) instead of generating `.rc`/`.manifest` files or calling `rc.exe`/`llvm-rc`. `examples/designer` declares `@(identity)`, `tools/trame` passes `data/icon.ico` through `windows_identity`, and checked-in `.rc`/`.res` files are removed.

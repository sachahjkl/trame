type: Changed

**Default 8 MiB stack reserve on Windows `--test` builds.** `toolbox.formula_build_plan` passes `/STACK:8388608` (`toolbox.WINDOWS_TEST_STACK`) to `lld-link` for Windows `--test` executables unless `extra_link_flags` already sets `/STACK:`, preventing stack overflows in large test packages.

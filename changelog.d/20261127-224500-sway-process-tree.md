type: Changed

**`trame:toolbox`: headless sway sessions cannot orphan and accept a memory bound** (`Sway_Options.memory_max`, `sway_program_pid`, `cgroup_memory_limit`): `sway_start` and `sway_program` now run sway and its clients under `trame:process` process trees (keeper, life pipe, `setsid`, `PR_SET_PDEATHSIG`, `pidfd`) so they exit with the parent even on `SIGKILL`; setting `memory_max` (for example `"2G"`) wraps sway in a `systemd-run --user --scope` with `MemoryMax` and `MemorySwapMax=0`.

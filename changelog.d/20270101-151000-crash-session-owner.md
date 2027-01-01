type: Fixed

**Recover interrupted sessions on macOS.** The next start reports a forced quit and leaves live instances alone.
If saving the report fails, Trame keeps the marker for another attempt.
Only the first `host.program_start` manages the process's crash session. `crash.install_once` reports ownership and handler installation separately.

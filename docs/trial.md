# Offline trials

Import `trame:trial`. Give each worker session a zero-initialized `trial.Clock`.
Serialize calls on that clock. Keep the same `trial.Config` throughout the session.

```fm
config := trial.Config {program = PROGRAM, days = 7, legacy_days = 30}
clock: trial.Clock
current := trial.tick(&clock, config)
```

Use a stable program folder across updates and profiles. Give development builds a separate folder.
Keep tests and screenshots away from the installed program's records.

Call `trial.tick` on a worker when the program decides to start or resume a trial.
Schedule further calls even while the window is idle. Publish the returned `trial.Status` to the interface.
The caller controls the frequency of updates. Call `trial.checkpoint(&clock, config)` on the worker at shutdown.

- `.Trial`: `days` counts remaining 24-hour periods, rounded up.
- `.Expired`: the full period has elapsed. `days` is zero.
- `.Invalid`: the clock, lock or records failed a check. `days` is zero.

The first tick saves both records. Later ticks use memory until a minute elapses or the trial expires.
An explicit checkpoint always checks storage. Under the program lock, Trame samples UTC and monotonic time
and reads both private copies. It keeps the greatest elapsed time for the same grant.
Concurrent sessions do not add their overlapping time. UTC counts time while the program is closed.

Set `days` at build time. Zero selects seven days. Changes affect new grants only.
For Ivoire, set `legacy_days` to 30. Zero rejects records without a duration.
Trame checks the original SHA-256 digest and stores the duration on the next successful checkpoint.
The state folder holds `trial.lock` and `trial-v1`. The configuration folder holds `trial-copy-v1`.
Older readers cannot read the extended records. A checksum detects damage.
If both copies disappear, a new process cannot recover the original start.

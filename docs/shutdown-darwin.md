# Shutdown on Darwin

Use `platform.run_shutdown(work: proc(data: rawptr), data: rawptr, bound: time.Duration = 0) -> bool` after the application loop returns.
Call it on the process's main thread. It works after the last window is hidden, closed or destroyed.

1. Stop accepting new application work before leaving the interface.
2. On the main thread, call `platform.darwin_close_panels(w)` for each remaining window before calling `run_shutdown`.
3. Pass the worker callback and its data to `run_shutdown`.
4. If the call returns `true`, read the callback's result from the data.
5. If the call returns `false`, keep the data for a retry.

The callback runs on a worker with its own Formula context and autorelease pool.
Keep the data and anything it borrows valid until the call returns. Keep cleanup that touches AppKit windows on the main thread.

AppKit can finish native work while the callback runs. Trame does not call `on_frame` or `ui.build`.
The shutdown pump does not start new native file or print panels. Close or discard outstanding requests before the call.
Closing or destroying a platform window invalidates its panel ownership. Hiding a window keeps that ownership.

A `true` result means the callback returned and the calling thread can see its writes.
Record the application's result separately. A `false` result means the callback did not run.
Trame returns `false` for a nil callback, a call from another thread, or re-entry during a native pump or shutdown.
Trame also returns `false` if the bound is negative or if the worker or watchdog cannot start.

## Deadline

A zero bound lets the callback run without a deadline.
If the bound is positive, Trame measures it from worker admission with a monotonic clock.
If the deadline expires before shutdown returns, Trame exits the current process immediately with code 124.
The watchdog runs independently of AppKit, so a blocked native callback cannot prevent the exit.
This exit skips normal process cleanup.

## Verification

Run the `darwin_shutdown_` platform tests on the isolated macOS CI desktop with `TRAME_DARWIN_DESKTOP_TEST=true`.
The tests bound the worker's wait for a native run loop callback.
Only isolated children test process exit. The parent bounds each child run and checks its exit code.

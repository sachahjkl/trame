# Desktop shutdown

Use `platform.run_shutdown(work: proc(data: rawptr), data: rawptr, bound: time.Duration = 0) -> bool` after the application loop returns.
Call it on the process's main thread on Linux, Windows or macOS.
It works after the last window is hidden, closed or destroyed, and for offscreen programs.
If a headless client can start on a worker, use `platform.is_main_thread()` to identify the process's main thread.
`run_shutdown` also checks for an active pump and can refuse a nested call.

1. Stop accepting new application work before leaving the interface.
2. On macOS, call `platform.darwin_close_panels(w)` on the main thread for each remaining window.
3. Pass the worker callback and its data to `run_shutdown`.
4. If the call returns `true`, read the callback's result from the data.
5. If the call returns `false`, keep the data for a retry.

The callback runs on a worker with its own Formula context. On macOS it also has an autorelease pool.
Keep the data and anything it borrows valid until the call returns. Keep window cleanup on the main thread.

The platform can finish native work while the callback runs. Trame does not call `on_frame` or `ui.build`.
On macOS, the pump does not start new native file or print panels. Close or discard outstanding requests before the call.
A Close request invalidates the window's panel ownership and cancels outstanding requests immediately.
After the client receives Close, its next poll of that window can dismiss the native sheet.
Call `platform.darwin_close_panels(w)` after arming the watchdog to dismiss the sheet explicitly, even after Close invalidates ownership.
Destroying the window or calling `cancel_close(w)` also dismisses the sheet. Hiding a window keeps its panel ownership.

A `true` result means the callback returned and the calling thread can see its writes.
Record the application's result separately. A `false` result means the callback did not run.
Trame returns `false` for a nil callback or a call from another thread.
An active frame, a native pump or a shutdown phase in progress also prevents admission. A native or scripted drag counts as a pump.
Trame also returns `false` if the bound is negative or if it cannot prepare resources for the call.

## Deadline

For several phases, set one deadline with `time.monotonic_advance(time.monotonic_now(), budget)`.
Call `platform.shutdown_begin(deadline)` on the main thread before any native cleanup.
An active frame, a pump, an existing scope or an expired deadline prevents admission.
Trame reserves the worker and any native completion event before it admits the scope.
If admission fails, Trame returns `false`. Keep the windows and their data for another attempt.

After admission, use `defer platform.shutdown_end()` in the same procedure.
Keep this scope open through the last worker and the final native destructor.
Trame defers paint and resize frames until the scope ends, including between worker calls.
End the scope from the caller outside a frame or pump. A callback in the pump cannot end it.
Between worker calls, the watchdog remains active even if a native window destructor blocks.
Every worker phase uses the reserved resources, including after the last window is destroyed.
A shorter bound can require a separate watchdog. If that watchdog cannot start, retry within the same scope.
Every refusal leaves its callback data with the caller.

With the default zero bound, `run_shutdown` inherits the scope's deadline. Outside a scope it waits without a deadline.
If the bound is positive, Trame measures it from entry with a monotonic clock. The earlier deadline applies.
The worker budget includes thread preparation. Trame arms a separate watchdog only after preparation succeeds and before the callback can start.
After admission, expiry ends the current process with code 124, the conventional `timeout` exit code.
The watchdog runs independently of the event pump, so a blocked native callback cannot prevent the exit.
This exit skips normal process cleanup.

## Windows event wait

After the last frame, call `platform.wait_for_shutdown(event, deadline)` on the main thread.
It pumps Win32 messages until the caller's event signals or the monotonic deadline expires.
It returns `Completed`, `Timed_Out` or `Failed`. It restores the first `WM_QUIT` and its exit code.
If a native callback calls `wait_handle` during shutdown, that wait leaves the message queue alone.
It never terminates the process. Keep the handle alive until every producer has finished, even after a timeout.
Trame does not close the handle.

## Verification

Run the `shutdown_` platform tests on Linux and Windows.
Use the same filter on the isolated macOS CI desktop with `TRAME_DARWIN_DESKTOP_TEST=true`.
The tests bound the worker's wait for a native run loop callback.
Only isolated children test process exit. The parent bounds each child run and checks its exit code.

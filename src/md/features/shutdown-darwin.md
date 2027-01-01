# Desktop shutdown

The last application frame closes admission. The main thread invalidates any remaining AppKit panels.
The application can then drain its workers even if it has no visible or live window.
This ordering also applies when the application keeps a hidden resident window.

## Pump boundary

Shutdown uses the application event pump without depending on a window. AppKit gets time to service its run loop and native completions.
The pump does not dispatch input or Trame panel and print requests. It does not update windows.
AppKit can still call delegates as it services its run loop. Those calls must not restart rendering, reopen a window or terminate the process.

The main thread owns the shutdown phase. An active frame, a native window pump and a shutdown phase each reject a nested call.
An offscreen frame can run outside the native pump, so pump state alone cannot establish that the last frame has ended.
The Windows event wait uses the same admission rule. A worker cannot dispatch the main thread's messages.
Headless clients such as Wren can run on a worker. They need to identify the main thread before choosing a shutdown path.
A failed admission cannot distinguish a worker from a nested call or a failed thread start.
The worker uses a fresh Formula context. On macOS, it also owns an autorelease pool.
A release store follows the callback and any pool drain.
An acquire load publishes the callback's writes to the main thread. The worker never touches the callback's data again.
On Linux and Windows, both threads retain the completion event until their own last access.

AppKit keeps its short native wait to observe publication even without an event.
Linux polls the completion event with the existing Wayland, X11 and session bus connections.
It does not open a new display or depend on an offscreen window's event queue.
Windows waits for the completion event and the thread's messages. It defers paint and restores the first quit message.
If a native wait fails after admission, wait on the publication word before releasing the callback's data.
The same Windows wait can time out for a GPU caller. That caller owns the event and keeps it alive for its producers.
A failed start leaves the callback and its data with the caller. A successful start requires publication before return.
The return value describes execution and publication. Only the application can report success of its work.

## Deadline

An application can alternate native teardown and worker phases. Arm one watchdog before the first native call.
Keep it armed until the last worker and the final native destructor return. A window destructor can block
between two successful worker calls. Recomputing the time left at the next call cannot interrupt that destructor.

The main thread owns one absolute deadline. Reject a nested scope, an active frame or pump, and a deadline already past.
Open the native completion pump only for each admitted worker. This lets the application perform native teardown
between calls and preserves the platform's own rules for synchronous completions. A refused worker leaves the
outer watchdog armed. Retrying the work cannot extend the deadline.

With no outer scope, zero leaves the wait unbounded. A negative bound always rejects admission.
A positive bound starts at entry and can shorten the outer deadline. Reuse the outer watchdog for a later deadline.
For an individual worker, keep its own watchdog pending until admission. A refusal cannot arm that watchdog.
The deadline includes preparation, publication and the return from the native pump.

The watchdog runs on a dedicated thread. It shares heap state with the main thread and has no pointer to the worker or its data.
It recomputes the remaining time after a wake or scheduling delay. A late start does not restart the deadline.
The main thread and the watchdog use one atomic claim to decide between return and process exit.
The main thread also checks the monotonic clock so a late watchdog cannot permit a late return.
Each thread retains the heap state until it finishes its last access.
Only the process shutdown API arms this watchdog. Expiry skips normal cleanup.
Exit code 124 follows the `timeout` convention and identifies an expired shutdown.
The Windows handle wait never terminates the process.

See the [shutdown guide](../../../docs/shutdown-darwin.md) for the application sequence.

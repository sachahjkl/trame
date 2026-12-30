# Shutdown on Darwin

The last application frame closes admission and invalidates native panels on the main thread.
The application can then drain its workers even if it has no visible or live window.
This ordering also applies when the application keeps a hidden resident window.

## Pump boundary

Shutdown uses the application event pump without a window. AppKit gets time to service its run loop and native completions.
The pump does not dispatch input or Trame panel and print requests. It does not update windows.
AppKit can still call delegates as it services its run loop. Those calls must not restart rendering, reopen a window or terminate the process.

The main thread owns the shutdown phase. An active native window pump and an active shutdown phase both reject a nested call.
The worker uses a fresh Formula context and an autorelease pool. A release store follows the callback and the pool drain.
An acquire load publishes the callback's writes to the main thread. The worker never touches borrowed storage again.
A detached thread can release its own resources after this publication.

A native wait has a short deadline. The main thread can therefore observe publication even when AppKit receives no events.
A failed start leaves the callback and its data with the caller. A successful start requires publication before return.
The return value describes execution and publication. Only the application can report success of its work.

## Deadline

A zero bound keeps the unbounded wait. A negative bound rejects admission.
A positive bound starts when the worker start succeeds, before the first AppKit call.
The deadline covers the wait for publication and the return from the AppKit pump.
AppKit can block inside a native callback even after the worker publishes its writes.

The watchdog runs on a dedicated thread. It shares heap state with the main thread and has no pointer to the worker or its data.
It recomputes the remaining time after a wake or scheduling delay. A late start does not restart the deadline.
The main thread and the watchdog use one atomic claim to decide between return and process exit.
The main thread also checks the monotonic clock so a late watchdog cannot permit a late return.
Each thread retains the heap state until it finishes its last access.
Expiry exits the current process with code 124. It cannot safely return control with an active borrow.

See the [shutdown guide](../../../docs/shutdown-darwin.md) for the application sequence.

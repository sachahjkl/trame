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

See the [shutdown guide](../../../docs/shutdown-darwin.md) for the application sequence.

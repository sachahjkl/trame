# Desktop shutdown

The last application frame closes admission. The main thread invalidates any remaining AppKit panels.
The application can then drain its workers even if it has no visible or live window.
This ordering also applies when the application keeps a hidden resident window.

## Panel retirement

When a native Close or Quit callback requests window closure, it revokes panel ownership and replies to pending requests immediately.
It leaves the native sheet alone so the client can receive Close and arm its watchdog before AppKit teardown.
Explicit panel closure, window destruction, and cancelling a close can retire the sheet.
The owner's next poll can also retire it, after a poll has handed Close to the client.

The retired registration selects the sheet, including an unowned file panel when the last owner closes.
A native completion before retirement removes the need to cancel that sheet.
If retirement is authorized during attachment, it waits until attachment returns.
Native print setup owns its data so a cancelled worker can return while the native sheet still exists.

## Pump boundary

Shutdown uses the application event pump without depending on a window. AppKit gets time to service its run loop and native completions.
The pump does not dispatch input or Trame panel and print requests. It does not update windows.
AppKit can still call delegates as it services its run loop. Those calls must not restart rendering, reopen a window or terminate the process.

The main thread owns the shutdown phase. An active frame, a native window pump and a shutdown phase each reject a nested call.
Native callbacks cannot end a scope. The caller ends it outside the pump, after the last phase.
An offscreen frame can run outside the native pump, so pump state alone cannot establish that the last frame has ended.
Likewise, a native paint or resize callback can be active before the application enters its frame gate.
Native and scripted drags mark the pump active through their synchronous drop callbacks.
Drag frames still use their normal admission rules. A drag pump and a shutdown pump serve different purposes.
The Windows event wait uses the same admission rule. A worker cannot dispatch the main thread's messages.
Headless clients such as Wren can run on a worker. They need to identify the main thread before choosing a shutdown path.
A failed admission cannot distinguish a worker from a nested call or a failed thread start.
Each callback uses a fresh temporary arena and a copy of the worker's initial Formula context.
On macOS, each callback also owns an autorelease pool. These lifetimes end before result publication.
The main thread publishes callback fields with release semantics. The worker reads them only after an acquire load.
The worker clears the fields before it publishes completion with a release store. The main thread acquires the result.
On Linux and Windows both threads retain the completion event until their last access.

AppKit keeps its short native wait to observe publication even without an event.
Linux polls the completion event with the existing Wayland, X11 and session bus connections.
It does not open a new display or depend on an offscreen window's event queue.
Windows waits for the completion event and the thread's messages. It defers paint and restores the first quit message.
A nested frame handle wait takes no input. Win32 can return a quit message even through a keyboard-only filter.
The completion word decides when the pump can return. Each native wake is consumed even if it is from an earlier phase.
Linux drains the event counter after polling. Windows uses an auto-reset event for the worker and checks the completion word again.
If a native wait fails after admission, wait on the publication word before releasing the callback's data.
The same Windows wait can time out for a GPU caller. That caller owns the event and keeps it alive for its producers.
A failed start leaves the callback and its data with the caller. A successful start requires publication before return.
The return value describes execution and publication. Only the application can report success of its work.

## Deadline

An application can alternate native teardown and worker phases. Arm one watchdog before the first native call.
Keep it armed until the last worker and the final native destructor return. A window destructor can block
between two successful worker calls. Recomputing the time left at the next call cannot interrupt that destructor.

The main thread owns one absolute deadline. Reject a nested scope, an active frame or pump, and a deadline already past.
Reserve the worker and its native completion event before admitting the scope. If preparation fails, the application
keeps its windows and its data for a retry. Each phase submits work to the same worker. The worker sleeps between phases.
Open the native completion pump only for each admitted phase. This lets the application perform native teardown
between calls and preserves the platform's rules for synchronous completions. A shorter deadline can require its own
watchdog. If that watchdog cannot start, the scope and worker stay available until the original deadline.
Keep the frame gate suspended between phases as well. A synchronous paint requests a later frame.
On macOS, leave a ready drawable pending and signal its tracking source when frame admission resumes.
At scope end, signal the worker to stop and release the main thread's ownership without joining.

With no outer scope, zero leaves the wait unbounded. A negative bound always rejects admission.
A positive bound starts at entry and can shorten the outer deadline. Reuse the outer watchdog for a later deadline.
Keep an individual watchdog pending until all fallible preparation succeeds. A refusal cannot arm that watchdog or publish work.
Arm the watchdog before publishing the ready state. The worker can start as soon as it sees that state, even before the wake.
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

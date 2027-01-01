# Window retirement

A detached view stops taking input and building as soon as its presentation ends. Its State can still be borrowed by
font work. Keep its Host at the same address until those borrows end. Do not join the shared chores pool to close a
window. A chore can wait for work that still runs on the interface thread.

Close admission before checking the font count. Disconnect linked publishers, let active publications finish, and
discard queued replies. A discarded reply runs its loss procedure. Font preparation and overlay text can retain
their count until this procedure runs. A producer that waits for a reply from the closing State must also accept
refusal or loss. The normal event loop still serves the other States.

The Host reaps detached windows between frames and in `hosts_due`. A Host event loop caps its wait while
retirements remain. The queue keeps children before their owners, even if they retire in different frames.
The last Host retains the shared renderer and font engine until the other Hosts finish. A renderer transferred
to a surviving Host stays usable while the old Host retires.

## Take a window off the screen before draining producers

After final shutdown admission, withdraw all Hosts on a Shared in two passes. First close every post queue
and detach every frame callback. Native panel dismissal can call back into the application or release a worker
that posts to a different window. Only then take the windows off the screen, including detached views.
Keep each Host in the shared list until its producers stop. They can still borrow the State and its callbacks.
If a nested view holds a font borrow, withdrawal must preserve the entire chain of owners.
The final worker waits for the borrow. A single pass then releases the children before the parents.
Refuse attempts to show a withdrawn window. Ordinary retirement withdraws one Host and leaves its peers running.
Neither path depends on the window's visibility flag. On Linux a close request clears that flag while the window
can still be on the screen. Clearing the close request to hide the window can admit a new frame.

On macOS, revoke panel ownership before ordering the window out. On Wayland, destroy the role and keep the
`wl_surface` until the renderer releases its surface. This avoids tearing down a Vulkan target during withdrawal.
The host can then destroy its native window after the renderer. A temporary hide needs a fresh surface on show
because a FIFO barrier can survive the old role. A withdrawn window never returns to the screen.
Pass the renderer only to a surviving Host. While a retiring Host still owns a target outside the shared list,
defer device rest. The list alone cannot account for all resources at that point.
After final withdrawal, refuse new windows on the Shared and keep the device until final release. A child
window can finish first. Its release must not rearm the rest deadline during the remaining cleanup.
The last native destructor ends this restriction. A later program can reuse the empty Shared.

## Retire Wayland input

The seat outlives a surface. Forget its input owner as soon as the role goes. A compositor can deliver
the end of a drag or a text composition later, or omit the leave for an object we already destroyed.
Discard marked text, pending edits and the old drop offer before another window can take focus.
Keep the input method setting and caret rectangle on their window. A temporary hide can restore these
on the window's next enter. It must not restore the composition or forward it to a different window.
Withdrawal never calls an application drop handler synchronously.

A late pointer or keyboard leave belongs to the surface named by the compositor. It cannot release
keys, buttons or a gesture on the next surface. A pending activation also belongs to one mapping.
Drop its token and frame request with the role. The old surface can still exist for the renderer.
When a window can return, release held buttons as lost before reporting pointer leave. Otherwise
its next frame can carry a press whose release went to a different surface.

## Finish retirement

For embedded Hosts, the application calls `host_close_begin` on the interface thread. It stops all direct
post producers before it checks `host_close_ready`. It keeps the Host and its callback data alive until
`host_close_finish` returns. At program shutdown, it can call `host_close_wait` on its shutdown worker.
Use the application's existing deadline and native completion pump. Keep the Shared's retirement list
exclusive to the worker until it returns, then finish the Hosts on the interface thread.
The `host_close` shortcut is for the end of the frame loop. On the main thread, it uses the program's shutdown
pump whenever retirement needs to wait, even if another Host remains. A positive bound admits one shutdown
scope before close preparation. Keep the watchdog armed through native window destruction even when no borrow remains.
Inside an application shutdown scope, use the default bound to inherit its deadline.
An admitted scope bars frames between worker phases, including direct calls to the Host and its paint hook.
With no scope, a discarded reply can still enter a frame before the close shortcut requests its pump.
Refuse that pump and keep the retirement available for retry after the frame.

An invalid budget, refused admission or another Host that blocks final release leaves the Host
available for retry. Keep its storage, callback data and shared resources until close succeeds. Offscreen tests on
a worker can wait directly with an unbounded close. They cannot start the main thread's pump.
While the pump runs, the shortcut refuses another close on the same Shared. The shutdown worker owns the
retirement list until it returns.
Discarding a reply can invoke its loss callback. Destroying a window can call its destruction hook.
Neither callback can enter another readiness check on that Host. Leave the retiring phase before either
operation. Only the readiness check returns to that phase.

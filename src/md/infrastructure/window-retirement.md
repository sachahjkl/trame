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

For embedded Hosts, the application calls `host_close_begin` on the interface thread. It stops all direct
post producers before it checks `host_close_ready`. It keeps the Host and its callback data alive until
`host_close_finish` returns. At program shutdown, it can call `host_close_wait` on its shutdown worker.
Use the application's existing deadline and native completion pump. Keep the Shared's retirement list
exclusive to the worker until it returns, then finish the Hosts on the interface thread.
The `host_close` shortcut is for the end of the frame loop. On the main thread, it uses the program's shutdown
pump whenever retirement needs to wait, even if another Host remains. A positive bound admits one shutdown
scope before close preparation. Keep the watchdog armed through native window destruction even when no borrow remains.
Inside an application shutdown scope, use the default bound to inherit its deadline.

An invalid budget, refused admission or another Host that blocks final release leaves the Host
available for retry. Keep its storage, callback data and shared resources until close succeeds. Offscreen tests on
a worker can wait directly with an unbounded close. They cannot start the main thread's pump.
While the pump runs, the shortcut refuses another close on the same Shared. The shutdown worker owns the
retirement list until it returns.

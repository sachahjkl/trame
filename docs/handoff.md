# Replace a running client

`trame:handoff` transfers control between two processes on Linux and Windows.
It does not choose, download or validate the update binary. Give it a path obtained from your signed updater.

1. Capture the application state in memory. Keep the current window responsive during restoration.
2. On a worker, call `run` with that snapshot and the verified candidate path.
3. Before opening the candidate's main window, pass its private argument to `open` on a worker.
4. Restore the snapshot and reconnect to the existing services. Render a usable frame before calling `ready`.
5. On a worker, call `wait` for `.Grant`, claim the application instance, and call `claimed`.
6. Wait for `.Commit`. Only then resume writes and commands in the candidate. Acknowledge it with `close`.

If a user action invalidates the snapshot, set the flag read by `Outgoing.cancelled`.
Handle the action once in the current window. Do not forward the action to the candidate.
In `cede`, ask the interface thread to check the flag after processing input from all windows.
If it accepts the transfer, stop dispatching input before releasing the instance name.
If the transfer fails, restore input in the current window after reclaiming the name.

The old application's `cede` callback runs only after the candidate reports readiness. Hold a separate claim lock
if ordinary starts can compete for the instance name. Use `finish(false)` to take the name back if the transfer fails.
The worker terminates and reaps a failed candidate before it calls this callback. Call `refuse` if restoration or
activation fails.

The `apply` callback receives the path of the final decision marker. If this callback changes files, persist that path
in the recovery record before the change. The file authorizes the new version only when it contains `handoff.DECISION`
exactly. Return false from `finish` to retain the marker for recovery.

Pass the canonical executable to `setup.Setup_Options.executable` if the candidate starts from a staging path.

`store.writes_suspend` prevents store workers from publishing profile files. Call `store.writes_quiesce` on a worker
before transferring write authority. Call `store.writes_resume` in the process that owns the profile.

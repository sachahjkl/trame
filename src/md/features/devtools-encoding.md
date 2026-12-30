# DevTools encoder admission

The interface thread admits captures before shutdown starts. Count a worker before launching it because it
can finish before the launcher returns. On refusal, undo that count. Otherwise shutdown waits for a worker
that never started. Formula copies the job into the thread payload, so no separate job allocation is necessary.

Keep screenshot requests in the server until admission succeeds. On refusal, discard the pixels and retry
the same rectangle through the normal capture loop. A stopped server can release the pending requests.
For a screencast, restore the ready phase and retry the same frame number. No client can acknowledge an unsent frame.

## Asynchronous startup

A worker prepares the server, startup job and title before the interface thread admits startup. Admission only
retains the window's prepared wake target and submits a chore. The worker checks the execution context and
environment, creates the target ID, binds loopback and launches the transport. The worker never reads the window.

The server starts pending. Only a fully started transport can publish ready. A compare-and-exchange
allows shutdown to win against any startup result. Until ready, service leaves all commands and interface state alone.
A dropped chore publishes refusal unless shutdown already won.

The caller owns every prepared server, including one it never submits. The queue and the server own separate
references to the startup job after admission. Shutdown can cancel an unclaimed job without waiting for the queue.
If the job already claimed the server, shutdown waits on the worker until its last access.
This keeps the server and wake target alive without requiring the queue to run before shutdown can finish.

## Split shutdown

The interface thread closes command admission after the last frame. Only this thread can release held input,
remove edits and abandon a pending renderer capture. Deferred commands, waits and presses must not run during shutdown.
The renderer's capture ticket lets DevTools abandon its request without keeping the renderer alive.

The worker owns the server after the handoff. It closes the transport, waits for encoders and frees the server.
The transport and the encoders must not borrow interface memory during this phase. A check of the stop flag alone
cannot protect a wake that has already started. The wake target needs a lifetime independent of the window.
If a window has no wake target, refuse startup before accepting commands that can leave the interface asleep.
On Windows, real windows on one interface thread share an event. A wait on one window must still wake for another.

Keep the transport's allocations on the process heap. Release interface-owned data on the interface thread
so the worker does not need the caller's allocator or callback data.

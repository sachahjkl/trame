# Large file transfers

The worker owns the selection snapshot. Resolve paths there, while the source generation is alive.
Pack the paths into one byte buffer and one directory of strings. The interface must never clone the paths,
join the text, encode each file or free each file separately. Prepare native representations before publication.

The clipboard outlives the initiating gesture. Transfer ownership only when the queue accepts the write.
A rejected write stays with the caller. A queued write must remain valid after the source selection disappears.
Preserve the order of writes and reads and the source identity at submission.

Cut requires a publication result before removing the source selection. Prepare text on a worker and keep the
same admission and acknowledgement contract on all desktop systems. Windows publishes from the clipboard worker.
On Linux, obtain evidence from the selection server without waiting on the window thread. If the backend cannot
confirm ownership, fail the write. A queued command or a flushed connection alone cannot authorize deletion.

On macOS a worker can finish after a copy in another program. A guarded write uses the last pasteboard
generation observed by the window's clipboard watch at the gesture. Reading the cache keeps AppKit out
of the action. An old sample can reject a valid copy. Never refresh the token on the worker or on retry:
that can authorize overwriting the newer copy. Check again in the pump immediately before clearing the board.
AppKit has no atomic conditional write. Keep one guarded write pending per window so the caller can distinguish
queue admission from publication before reporting success or activating a cut.

The paths and the cut marker must come from the same pasteboard generation. Reject a read that crosses a
change, even if both reads succeeded. Never retry a move against different files. A successful cut carries
a value token so the application can hand the files to its worker before queuing a clear. Compare the token
at execution, after earlier writes in the queue. The private store compares and clears under its lock.
AppKit only allows a final comparison immediately before clearing.

The event batch borrows clipboard results from the window queue. A file paste must survive another poll and
window destruction. Number the queue entries relative to the retired prefix. A number remains valid when
the queue moves or a nested pump appends more events. Transfer only the original file reply from the current
batch. Detach it before returning so a repeated take cannot create a second owner. The worker releases the paths.
Keep local clipboard paths immutable and counted. A paste and the store can use the same bytes. Replacing the
clipboard while a paste runs drops only the store's reference. An external offer owns the decoded paths outright.

The drag borrows the prepared batch through the native session. The source must retain the batch across
nested frames even when the window closes. A deferred start needs the same live gesture and selection.
The application discards stale work. Release native representations on a worker after the session returns.
Never turn a failed preparation into a partial file list.

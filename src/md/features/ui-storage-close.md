# Close UI storage in two steps

Close view windows, cancel UI deliveries and detach owners on the interface thread. Move the detached close list to a
worker. The worker drains and joins persistent writers. A refused submission leaves the close list with its owner.

An intermediate close cannot pause another window. Submit the first detached node to the regular chores queue.
The links already own every later node. This needs no allocation and borrows no window address. Use ordinary
priority because a pending file dialog save in that queue must start before its close can wait for it.
Successful submission transfers all nodes. Drain accepted work before exiting.

For file dialogs, keep any list the caller did not detach in the closing State. `destroy_ready` tries to
transfer it without waiting. After refusal, the next pass can retry. `destroy_wait` finishes any retained list
on the shutdown worker, even after the pool has closed. Never issue storage I/O from `destroy_begin`.

The detached list holds interface history: picker folders, window layouts and recent palette choices.
Wait for accepted writes to finish so a new process cannot race the old writers. A failure to remember
this history does not prevent a restart. Keep documents, drafts, application sessions and preferences
out of this list. Their owners must check the final save result before requesting a restart.

A persistent file has one stable owner while a close is pending. Reopening the path reuses its in-memory state and
the same writer. The close can retire the owner only after its writes stop and the last release still matches.
Registry locks cover ownership changes only. They never cover disk I/O or a join.

When a window receives a layout from another window, applying it must not overwrite the saved layout.
Pause publication for this view owner only. Keep the cache attached and do not replay temporary edits on resume.

The palette's startup read and a pre-read close share the original file contents. A pre-read close saves a snapshot
of local choices merged with that baseline. Reopening must not add those same choices again from the just-written file.

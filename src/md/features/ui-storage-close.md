# Close UI storage in two steps

Close view windows, cancel UI deliveries and detach owners on the interface thread. Move the detached close list to a
worker. The worker drains and joins persistent writers. A refused submission leaves the close list with its owner.

A persistent file has one stable owner while a close is pending. Reopening the path reuses its in-memory state and
the same writer. The close can retire the owner only after its writes stop and the last release still matches.
Registry locks cover ownership changes only. They never cover disk I/O or a join.

When a window receives a layout from another window, applying it must not overwrite the saved layout.
Pause publication for this view owner only. Keep the cache attached and do not replay temporary edits on resume.

The palette's startup read and a pre-read close share the original file contents. A pre-read close saves a snapshot
of local choices merged with that baseline. Reopening must not add those same choices again from the just-written file.

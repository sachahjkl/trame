# Save Fidget settings and Todo tasks

Publish one complete snapshot after a build changes the saved data. The writer owns its formatting buffers and
reuses them. It coalesces snapshots and writes the file on its worker. An idle frame does not format a snapshot.
When the writer refuses a snapshot, retain the edit and request a later frame. Todo formats directly into the
writer's reserved storage on a dirty frame.

After the last frame, detach DevTools and close UI admission. The shutdown worker submits any edit the writer
still owes, drains the writer and waits for UI retirement. The native pump stays active while this worker runs.
Finish UI and renderer destruction on the interface thread. Produce Fidget's benchmark report on the shutdown
worker after collecting the last sample.

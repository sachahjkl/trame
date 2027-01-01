# store: small files of keys and values

`#import "trame:store"`. Pure Formula (`std:` and the toolkit's `fsx`), any target.

A program remembers small things outside its preferences: the last session, the server chosen, what a list ranks first, a
zoom per item. `store` reads the file on the caller's thread and writes it atomically on its worker.
Use the queued procedures during frames.

Preferences with a type, bounds and a settings page are `config`'s ([config.md](config.md)); `store` is for the rest.

## A store

```formula
s: store.Store
store.open(&s, path, '=')                  // reads the file; its worker starts
value, ok := store.get(&s, "server")       // a copy (temporary allocator by default)
store.set(&s, "server", "Home")            // in memory; the file follows
store.remove(&s, "server")
for e in store.list(&s) { use(e.key, e.value) }
store.flush(&s)                            // the end of the program: on the disk when it returns
store.close(&s)                            // flushes, ends the worker, frees
```

| Procedure | |
|---|---|
| `open(s, path, separator = '\t', wait_ms = WAIT_MS, most_ms = MOST_MS, private = false, on_failed = nil, user = nil, allocator) -> (loaded: bool)` | reads `path` on the calling thread; false: no file (the store starts empty) |
| `get(s, key, allocator = context.temp_allocator) -> (string, bool)` | a copy of the value |
| `set(s, key, value) -> bool` | false: the line cannot hold them (below) |
| `remove(s, key)` | |
| `replace(s, entries: []Entry)` | every entry at once, in that order (a list rewritten whole) |
| `list(s, allocator)`, `keys(s, allocator)`, `count(s)` | copies, in the file's order |
| `flush(s)` | Wait for pending writes to finish. Returns without writing if publication is suspended. |
| `close(s)` | Finish pending writes if enabled, join the worker and clear the store. |

The direct access procedures take the store mutex. Use them outside frames. `get`, `list` and `keys` return copies.

A zero `Store` is in memory only (no path, no worker): a test's, or a program run without a profile.

For an interface that keeps its current values, use `open_queued` at startup.
It accepts the same `separator`, `wait_ms`, `most_ms`, `on_failed` and `user` options as `open`.
Read the initial values with `list`. Then use `set_later` and `remove_later`.
These procedures allocate and copy the request without taking the store mutex or waking the worker.
The worker applies accepted requests in order. If allocation fails, retain the edit for retry.
An invalid request or unavailable worker also returns false. An empty path accepts without storing the request.
Call `flush` on a worker before reading back queued changes.
Stop producers before calling `close` on a worker.

On a worker, `prepare_close(s, claim, user)` waits for publication and asks `claim(user)` to retire the store.
The claim must only check and update in-memory ownership. It runs under the saver mutex.
Return true only when no producer can submit another change.
If the claim succeeds, the saver starts no more writes. Call `close` to join and release it.
If the claim fails, the store stays open. Use `writer_prepare_close` with a `Writer`.
If writes are suspended, retirement can discard a pending snapshot. `writer_close` reports that loss.

## When it reads, when it writes

`open` and `open_queued` read on the calling thread. If the first frame needs the values, open the store
in a [startup worker](tasks.md#required-startup-work) before `host_open`. Pass the address of the final store.
Do not copy an open store. If a window is already open, use a background task and publish the result when ready.

`set`, `remove` and `replace` change memory only, then wake the worker. The worker writes the file once the changes rest
for `wait_ms` (default `WAIT_MS`, 1 s), and at most `most_ms` (default `MOST_MS`, 5 s) after the first change that is
not written: a value that changes without end still reaches the disk. A `set` of the value already there changes nothing.

The worker takes the whole content under the mutex, then releases the mutex before writing.
It writes through `fsx.write_atomic` with `flush`: a temporary file beside the file, synced, renamed over it. It makes the
file's folder first, so the first start needs no folder. `private` creates the file readable by its user only (a file
that holds a password, even sealed: [fsx.md](fsx.md)).

`on_failed(user, path)` runs on the worker after a write that failed. A program posts it to its interface
(`ui.post`, [post.md](post.md)) to say so. The changes stay in memory, and the next change writes them again.

## The file

One entry per line: `key<separator>value`, then `\n`, in the order the keys were first set. The key ends at the first
separator, so a value can hold the separator (`name\turl\tpassword`: the key `name`, the value `url\tpassword`).
There are no escapes, so the files a program wrote by hand before load as they are. A key cannot be empty, cannot hold
the separator or a line break, and a value cannot hold a line break: `set` refuses them.

When it reads, `open` drops a leading byte-order mark and the `\r` of a CRLF line. It skips a line with no separator, or
whose key was seen already (the first one stays).

## Kept values: a number per id

A `Kept` holds a number per id over a store the program opens (a session's zoom, a shell's, a pane's width per
document). A value at its rest is not kept: forgotten, it follows the rest when the rest changes (a preference the
person sets later). The numbers are read once, at `kept_load`, so a frame that shows them reads no text.
Give the store to one owner. Load it before the first frame. Read changes immediately with `kept_of`.
The file worker applies changes in order. Outside the frame, call `flush` before reading the file directly.
Without a file, the same owner updates the entries in memory.

```formula
k: store.Kept
store.kept_load(&k, &app.stores.zooms, least = 0.5, most = 3)   // (each clamped; 0 and 0: no clamp)
zoom := store.kept_of(&k, session_id, rest = prefs_zoom)
store.kept_set(&k, session_id, 1.25, rest = prefs_zoom)       // (at the rest: forgotten, its line goes)
store.kept_forget(&k, session_id)                            // (its subject is gone)
store.kept_destroy(&k)                                       // (the store is the program's to close)
```

## A Writer: a file the program formats

A `Writer` accepts complete snapshots, such as JSON or a preference file. Give it a stable address.
Call `writer_open(&w, path, queued = true)` before the frame loop or on a startup worker.
It starts the saver without reading the file. The default `wait_ms = 0` adds no debounce.

Pass `on_saved = proc(user: rawptr, text: string)` and `user` to receive the exact bytes of each successful write.
The saver calls it outside the mutex, after the write and before it releases the bytes.
This includes merged, queued and final writes. Opening the writer and failed writes do not call it.
Copy any bytes you need after the call. Keep `user` alive through `writer_close`.
Do not flush, drain, close, reload or otherwise wait for the same writer from `on_saved`.
The saver marks the write complete only after the callback returns.

### Publish from a frame

```formula
publish :: proc(writer: ^store.Writer, text: []byte, version: u64, accepted: ^u64) {
	if version != accepted^ && store.writer_put_later(writer, text) {
		accepted^ = version
	}
}
```

`writer_put_later` copies the bytes before it returns. The formatter overload takes `user` and a callback
of type `proc(user: rawptr, allocator: Allocator) -> (data: []byte, complete: bool)`.
It calls the formatter on the publishing thread. Use the supplied fixed allocator for the result and any formatting scratch.
Return only complete bytes from that storage. The callback must not wait or read data owned by another thread.

Publication takes no saver mutex, does not wake the saver, and uses no system allocation.
The saver allocates and grows the reusable buffers on its worker. Startup, a busy buffer or a large snapshot can cause refusal.
An unopened, failed or sealed writer also refuses publication.
If publication fails, keep the current edit and retry from a later frame. If frames end first, give the last edit to the shutdown worker.
Success transfers the snapshot and needs no further frame. It does not report a successful disk write.

### Finish on a worker

Stop the frame publisher before using the regular writer or closing it at shutdown.
If the latest edit was refused, format it on the shutdown worker and call `writer_put`.
It copies the bytes under the saver mutex and returns false if it cannot accept them.
Report a failed final put. Call `writer_close` to drain pending writes, join the saver and release the writer.
`writer_flush` includes the queued snapshot and does not report disk status.
`writer_close` returns false if the saver was absent, the last write failed, or work remains unsaved.
Use `on_failed(user, path)` to track write errors. Keep its data alive through close.

Use `writer_put_merged(&w, data, merge, user)` when a write must preserve data the program has not yet read.
The saver reads the disk file and calls `merge(user, disk, data, output)` just before the write.
It borrows `user` until the merge runs or is replaced. Keep it alive through flush or close if the merge can still run.
A later accepted snapshot replaces earlier pending bytes and any pending merge. A write already in progress finishes first.

### Supply changes from a journal

Use `writer_open(source = ...)` for a `Writer_Source` instead of `queued = true`.
The producer owns admission, capacity and the bytes for each accepted change.
The saver polls `pending(user)` under its mutex. A drain can also call `pending`.
Only the saver calls `take(user, output)`. Consume complete batches and encode one complete file.
If encoding fails, return false. The saver reports the failure and leaves the file intact.
Keep the source and `user` alive through close. Neither callback can call back into the writer.

After stopping publication, call `writer_drain` on a worker to check the last write result.
It returns true only after a drain with no failed write. It does not check the file contents or retry failed writes.
Use `writer_drain_result` to distinguish `.Write_Failed` from `.Refused` and `.Drained`.
A drain is refused during suspension, reload or close, or if the saver is absent.

If unpublished edits remain at shutdown, build a complete replacement on the worker.
Call `writer_put_final` to copy it and detach the source under the same mutex.
A refusal keeps the source attached. An authorized write finishes before the final write.
Call `writer_close` to join the saver. The caller still owns the detached source.

### Reload from disk

If the owner reloads the file, stop publishing snapshots. Call `writer_reload_begin` on the queued writer.
This closes admission without waiting. On the reader worker, call `writer_reload_wait` before opening the file.
It drops pending text and waits for a write that the saver already authorized.
After the owner adopts the result, call `writer_reload_end(adopted = true)` before publishing again.
This clears the previous baseline's write result. When cancelling a reload, omit `adopted` to keep that result.
Keep the writer alive through the read. Do not flush the writer during a reload.
During a reload, `writer_prepare_close` returns false without calling the claim or dropping pending text.
Retry retirement after `writer_reload_end`.

## Close UI storage without waiting

Pass a zero `ui.Storage_Close` to a UI storage detach procedure on the interface thread.
The detached list owns its data and does not borrow the window.
Between frames, call `ui.storage_close_submit(&close)` to transfer the whole list to the regular chores queue.
If it returns true, the caller's list is empty. If it returns false, keep the list and retry.
At shutdown, call `ui.storage_close_finish(&close)` on the shutdown worker for any list you still own.
Drain the chores before process exit so accepted close jobs also finish.

The list saves picker history, view layouts and recent palette choices. A failed write can lose this history.
For data required at restart, use a separate writer. If `writer_close` reports failure, cancel the restart.

## Recent lists

`Recent` keeps a capped newest-first list of documents or folders persisted over `Kept` (`recent_load(&r, &s, cap)`,
`recent_add(&r, id)`, `recent_remove(&r, id)`, `recent_clear(&r)`, `recent_items(&r)`, `recent_destroy(&r)`).
`recent_items` returns the in-memory slice newest first without allocations or disk calls.

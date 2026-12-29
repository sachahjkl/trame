# Calls posted from other threads (`ui.post`)

A thread that reads the network (server-sent events, a WebSocket), decodes an image or waits on a process must not touch
the interface's data: `ui.post` hands a call to the interface's thread instead. The call runs at the start of the next
`ui.begin_build`, before the input is read and the tree is built, so the frame sees the new data. The window is woken
(`platform.wake`) when the first call arrives after a drain: a loop asleep in `platform.wait_event` makes a frame.

```formula
on_line :: proc(data: rawptr, word: u64) {           // on the interface's thread
	line := strings.string_from_ptr((^u8)(data), int(word))
	append(&app.lines, line)
}

// on the network thread
line := strings.clone(text)
if !ui.post(&app.ui_state, on_line, raw_data(line), u64(len(line))) { delete(line) }   // closed: never runs
```

Example: `examples/stream` (`trame build stream`).

## API

| Procedure | |
|---|---|
| `post(s: ^State, fn, data = nil, word = 0) -> bool` | from any thread; false when the queue is closed or full with `.Fail` |
| `post(w: ^platform.Window, fn, data, word) -> bool` | the same through the window the State is built for (`Build_Params.window`); false before the first build |
| `post_configure(s, capacity, overflow, per_build, on_drop)` | before any thread posts: ring size (default 1024), what a full ring does (default `.Block`), calls run per build (default 512), what frees the data of calls that never run |
| `drain_posts(s, budget = -1) -> int` | runs the calls waiting; `begin_build` calls it, an app may call it elsewhere in its loop |
| `posts_pending(s)`, `post_stats(s)` | calls waiting; counters (posted, run, dropped, spilled, blocked, refused, wakes) |
| `set_post_wake(s, wake, user)` | who to wake when the loop does not wait on the window (its own event, a socket) |
| `post_close(s)` | refuses further posts and releases the producers waiting on a full ring |

`fn` is `proc(data: rawptr, word: u64)`: a pointer and a word travel with it.
A message that fits in the ring needs no allocation. The callback runs with the interface thread's context.

`needs_frame` is true while calls wait beyond the last build's budget: a burst of ten thousand lines is spread over
frames instead of freezing one.

## Full ring (`Post_Overflow`)

For a service that must stop without waiting for the interface, `post_queue_push(..., grow = true)` uses the spill list
when the ring fills. A closed queue or an allocation failure still refuses the post.

| Mode | A push on a full ring | Lost messages |
|---|---|---|
| `Block` (default) | waits until the interface drained some (a futex; the window is woken again every 50 ms meanwhile) | none |
| `Drop_Oldest` | drops the oldest message waiting (`on_drop` gets it) and goes in | the oldest |
| `Grow` | waits in a list behind the ring (an allocation and a lock per spilled message) | none |
| `Fail` | returns false | the refused one (the producer decides) |

A `Block` push from the interface's own thread (a call that posts, on a full ring) cannot wait for itself: it spills as
`Grow` does.

When a spill is pending, new posts use the same list until the owner takes the last spill.
An ordinary post can fail if allocation of its spill node fails.

## Order and guarantees

- The calls of one thread run in the order it posted them, in every mode (spilled calls included: once a call spilled,
  the producers keep spilling until the interface emptied the list).
- The ring is Vyukov's bounded multi-producer queue: a compare-and-swap per push and per pop, no lock.
- A wake is asked once per drain, not once per call.
- Reserved replies use the same order, wake and drain budget. They can spill without allocation or a wait for ring space.
  In `Drop_Oldest` mode, reserved replies always use the spill list so the ring cannot discard them.
- Shutting down: `post_close`, join the threads that post, then `ui.destroy` (the calls left go to `on_drop`). Destroy
  the State before the window (the window forgets the State then).

If queued cleanup can block, use this shutdown sequence:

1. After the last build, call `ui.post_close(s)` on the interface thread.
2. On a worker, stop and join all direct producers that use `post_state` or `post_window`.
3. Give the worker exclusive access to the State. Keep its fonts and callback data alive.
4. Call `ui.post_discard_closed(s)` on the worker. A nil or open State returns `false` without changes.
5. After the worker returns, call `ui.destroy(s)` on the interface thread.

The worker disconnects linked producers and waits for active posts. It runs `lost` and `on_drop` for queued calls.
It never runs `done`. Use this sequence only if the callbacks and the spill allocator support the worker thread.
Repeated calls on the closed State discard each message once. Native hooks stay attached until `ui.destroy`.

The queue itself is `ui.Post_Queue` (`post_queue_init`, `post_queue_push`, `post_queue_drain`...), usable without a
State by a loop of its own. Tests: `tests/post`.

## Work off the interface's thread

`ui.task(s, work, done, data)` runs `work` on the chores and posts the reserved reply.
If you run work on another thread, use `ui.task_reply_reserve` before admitting work that requires a reply.
See [tasks.md](tasks.md) for reservation and ownership rules.

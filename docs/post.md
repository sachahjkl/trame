# Calls posted from other threads (`ui.post`)

A thread that reads the network (server-sent events, a WebSocket), decodes an image or waits on a process must not touch
the interface's data: `ui.post` hands a call to the interface's thread instead. The call runs at the start of the next
`ui.begin_build`, before the input is read and the tree is built, so the frame sees the new data. The window is woken
(`platform.wake`) when the first call arrives after a drain: a loop asleep in `platform.wait_event` makes a frame.

```formula
post_owned :: proc(state: ^ui.State, deliver, dispose: ui.Post_Proc, data: rawptr, word: u64) -> bool {
	if ui.post(state, deliver, data, word) do return true
	dispose(data, word)
	return false
}
```

Example: `examples/stream` (`trame build stream`).

## API

| Procedure | |
|---|---|
| `post(s: ^State, fn, data = nil, word = 0) -> bool` | From any thread. Returns false if the queue is closed, is full in `.Fail` mode, or cannot allocate spill storage. |
| `post(w: ^platform.Window, fn, data, word) -> bool` | the same through the window the State is built for (`Build_Params.window`); false before the first build |
| `task_next(s: ^State, done: Post_Proc, data: rawptr, lost: tasks.Work = nil) -> bool` | On the State's owner thread, schedules a continuation without using a worker. |
| `post_configure(s, capacity, overflow, per_build, on_drop)` | before any thread posts: ring size (default 1024), what a full ring does (default `.Block`), calls run per build (default 512), what frees the data of calls that never run |
| `drain_posts(s, budget = -1) -> int` | runs the calls waiting; `begin_build` calls it, an app may call it elsewhere in its loop |
| `posts_pending(s)`, `post_stats(s)` | calls waiting; counters (posted, run, dropped, spilled, blocked, refused, wakes) |
| `set_post_wake(s, wake, user)` | who to wake when the loop does not wait on the window (its own event, a socket) |
| `post_close(s)` | refuses further posts and releases the producers waiting on a full ring |

`fn` is `proc(data: rawptr, word: u64)`: a pointer and a word travel with it.
A message that fits in the ring needs no allocation. The callback runs with the interface thread's context.
The queue does not copy the payload. On false, the producer still owns it.
Pass a non-nil procedure. The payload can be nil and still goes to `on_drop` if the queue discards the post.
On true, release it in the delivery callback or in the queue's `on_drop` callback.
In the example, configure `dispose` as `on_drop` before producers start. Use the same payload type for all posts on that queue,
or make the callback distinguish their types. The callback must support the thread that discards the message.

`needs_frame` is true while calls wait beyond the last build's budget: a burst of ten thousand lines is spread over
frames instead of freezing one.

## Full ring (`Post_Overflow`)

For a service that must stop without waiting for the interface, `post_queue_push(..., grow = true)` uses the spill list
when the ring fills. A closed queue or an allocation failure still refuses the post.

| Mode | A push on a full ring | Lost messages |
|---|---|---|
| `Block` (default) | waits until the interface drained some (a futex; the window is woken again every 50 ms meanwhile) | none |
| `Drop_Oldest` | drops the oldest message waiting (`on_drop` gets it) and goes in | the oldest |
| `Grow` | adds the message to a spill list (an allocation and a lock per spilled message) | none if admitted |
| `Fail` | returns false | the refused one (the producer decides) |

A `Block` push from the interface's own thread (a call that posts, on a full ring) cannot wait for itself: it spills as
`Grow` does.

When a spill is pending, new posts use the same list until the owner takes the last spill.
An ordinary post can fail if allocation of its spill node fails.

## Order and guarantees

- The calls of one thread run in the order it posted them, in every mode (spilled calls included: once a call spilled,
  the producers keep spilling until the interface emptied the list).
  If A and B are waiting and A posts C before starting a nested drain, that drain takes B before C.
  Each drain counts only the callbacks it starts against its own budget.
- The ring is Vyukov's bounded multi-producer queue: a compare-and-swap per push and per pop, no lock.
- A wake is asked once per drain, not once per call.
- An internal wake marker counts against the drain budget. Discarding it calls no application callback.
- Reserved replies use the same order, wake and drain budget. They can spill without allocation or a wait for ring space.
  In `Drop_Oldest` mode, reserved replies always use the spill list so the ring cannot discard them.

## Continue on the next drain

Use `ui.task_next` to advance work already on the interface thread, such as one batch of an import per build.
Pass a non-nil `done` callback. The earliest delivery is `done(data, 0)` in the next outer `ui.drain_posts`, including
the drain in `ui.begin_build`. A callback cannot run its continuation by starting a nested drain. The continuation
uses the same wake and budget as other replies. A full ring cannot drop an accepted continuation.

On immediate refusal, `ui.task_next` returns false and calls `lost(data)` before returning, if supplied.
If the queue closes or discards the continuation before delivery, `lost(data)` runs once instead of `done`.
Disposal can run on the shutdown worker.

## Close delivery

Direct producers that call `post_state` or `post_window` borrow the State or window. A closed queue rejects new posts
and releases producers waiting for space. It does not stop those producers or extend the lifetime of their destination.
Stop them before releasing either object. Use [counted links](tasks.md#uitask-the-work-there-the-result-here) for producers that can outlive a State.

Follow the [Host shutdown sequence](getting-started.md#shutdown) for a Host. For a standalone State:

1. After the last build, call `ui.destroy_begin(s)` on the interface thread. This closes post admission.
2. Stop and join direct producers on the shutdown worker.
3. Give that worker exclusive access to the retiring State. Keep its fonts and callback data alive.
4. On that worker, call `ui.post_discard_closed(s)`, then `ui.destroy_wait(s)`.
5. After the worker returns, call `ui.destroy_finish(s)` on the interface thread. Then destroy the native window.

`post_discard_closed` returns false for a nil or open State. For a closed State it disconnects linked producers
and waits for active linked posts to leave. It runs loss callbacks for queued messages and no delivery callbacks.
Keep the spill allocator and loss callbacks usable on the worker. `destroy_wait` finishes retained storage and waits for font borrows.
When another window stays open, `destroy_ready` can discard messages on the interface thread between frames.
Keep `on_drop` and `lost` free of waits and I/O on every thread.

The queue itself is `ui.Post_Queue` (`post_queue_init`, `post_queue_push`, `post_queue_drain`...), usable without a
State by a loop of its own. Tests: `tests/post`.

## Work off the interface's thread

`ui.task(s, work, done, data)` runs `work` on the chores and posts the reserved reply.
If you run work on another thread, use `ui.task_reply_reserve` before admitting work that requires a reply.
See [tasks.md](tasks.md) for reservation and ownership rules.

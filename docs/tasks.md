# Work off the interface's thread

The interface's thread makes no system call: no file read or written, no process started, no D-Bus call that waits,
not even a `stat`. Each of them can take a second (a disk asleep, a network share, polkit), and the window freezes for
it. Such work runs on another thread, and its result comes back to the interface's thread to be shown.

## Required startup work

Before calling `host_open`, use `tasks.run_startup(work, data)` for work that must finish before the first window.
Put the required initialization in one `work(data)` callback. The call starts one worker and joins it before returning.
True means the callback finished. Store the result of the work in `data`. The caller can pass a pointer to stack data.

The worker uses `os.heap_allocator()` for allocations that must survive the join. Its temporary allocations expire on exit.
The blocking contract rejects nonblocking callers. A call from a marked interface thread returns false without running
the callback, even between frames. If a test already built a frame, use `testkit.run_worker` for fixture work.

## ui.task: the work there, the result here

```formula
Probe :: struct {
	path: string,
	result: ^bool,
	found: bool,
}

probe_free :: proc(data: rawptr) {
	job := (^Probe)(data)
	memory.free(job.path, os.heap_allocator())
	memory.free(job, os.heap_allocator())
}

probe_file :: proc(state: ^ui.State, path: string, result: ^bool) -> bool {
	heap := os.heap_allocator()
	job := memory.new(Probe, heap) or_else nil
	if job == nil do return false
	job.path = strings.clone(path, heap) or { memory.free(job, heap); return false }
	job.result = result
	work :: proc(data: rawptr) {
		job := (^Probe)(data)
		job.found = os.exists(job.path)
	}
	done :: proc(data: rawptr, _: u64) {
		job := (^Probe)(data)
		job.result^ = job.found
		probe_free(job)
	}
	return ui.task(state, work, done, job, probe_free)
}
```

| Procedure | |
|---|---|
| `task(s, work, done, data, lost = nil)` | Call on the interface thread. The worker runs `work(data)`. At a later build, the interface thread runs `done(data, 0)`. On refusal or loss, `lost(data)` runs instead. When `done` is nil, the worker posts no result. |
| `chore_submit(work, data, options = {})` | Submit immediate work without posting a result. False leaves ownership of `data` with the caller. The submission ring can be full, disabled or closed. |
| `chores_running()` | Get the current pool without starting it. Returns nil if there is no pool. Check whether submission succeeds because the pool can close. |
| `chores()` | Get or start the process pool. `ui.init` starts it before the first build. During a stop it returns the stopping pool, which refuses submissions. Allocation failure can return nil. |
| `chores_stop(bound = CHORES_STOP_BOUND)` | At application shutdown, close submissions, drain work and join the workers. A timeout returns false and does not interrupt work. After the stop returns, the next call to `chores()` can start a new pool. |

Give the job its own inputs and use an allocator that supports the threads involved.
Keep the result destination alive until delivery, or close delivery before freeing it.
The worker and `lost` must not use that destination. In the example, only `done` uses `result`.
If `ui.task` returns false, it has already called `lost` when supplied. Do not free the same data again.
If `done` is nil, release the job's data from `work` on success and from `lost` if work never starts.
Use `lost` for refused submissions, tasks discarded by the pool, and replies that cannot reach the State.
It can run on the submitting thread, a worker or the thread that discards replies.
During window retirement, the interface thread can discard replies between frames.
Keep `lost` free of waits and I/O. Release the reply's resources without touching a retired window.

Stop the chores only at application shutdown. Closing one window must not wait for the process pool.
If the application uses the [portable shutdown budget](getting-started.md#shutdown), let that budget cover the drain.

A thread of the program's own (a reader that lives as long as a child, [terminal.md](terminal.md)) posts through a link:

| Procedure | |
|---|---|
| `task_link(s) -> ^Task_Box` | On the interface thread, get a counted link that outlives `s`. If allocation fails, the call returns `nil`. |
| `task_link_release(link)` | Release a link once, from any thread. |
| `task_link_wake(link)` | After publishing a result on a worker, ask the State to drain. This does not wait for queue space. A disconnected link does nothing. |
| `task_reply_reserve(link) -> ^Task_Reply` | From any thread, reserve storage for one reply. A nil result refuses the reservation. |
| `task_reply_post(reply, done, data, lost = nil) -> bool` | Consume the reservation from any thread. `false` means refusal and `lost(data)` has run if supplied. `true` means admission. If the State closes before delivery, `lost(data)` replaces `done(data, 0)`. |
| `task_reply_release(reply)` | From any thread, consume an unused reservation. No callback runs. |
| `task_link_post(link, done, data, lost = nil)` | From any thread, post a message without a reservation. If the post fails or the State closes before delivery, `lost(data)` runs instead. |

Reserve the reply before you admit the work. If the result is nil, the caller still owns the work and its data.
After a reservation succeeds, you can release the link. Call either `task_reply_post` or `task_reply_release` exactly once.
The reservation only checks that storage is available. If the destination is already closed, posting calls `lost`.
Pass a non-nil `done` to `task_reply_post`. The post uses the reserved storage and does not wait for ring space.

An accepted `ui.task`, `ui.task_latest` or `ui.task_shared` reserves its reply as part of submission.
Ring saturation and post allocation failures cannot discard a reserved reply.

## Follow folders

Keep a `^ui.Folder_Watch` on the State's interface thread. Call
`ui.folder_watch_start(state, changed, user)` with an initialized State. If it returns nil, no callback runs.

Call `ui.folder_watch_set(watch, paths)` to replace the list of folders. The call copies the path strings and returns
without waiting for the file system. A false result leaves the previous request in place. Pass an empty list to follow
no folders.

`changed(user, paths)` borrows a `collections.Map(string, bool)` on the interface thread during post delivery.
Read each reported folder again. A newly activated folder is reported once to cover changes before activation.
Reports can group changes and omit folders removed from the request. An empty map reports once if the native watch
cannot start or stops after an error. Call `ui.folder_watch_stop` on that handle before starting a replacement.

Call `ui.folder_watch_stop(watch)` once before freeing `user` or destroying the State. No further callback runs after
the call. The native watch closes on the worker, without a join on the interface thread.

## Replace a read without waiting

Keep one zero-initialised `ui.Task_Slot` per purpose. Call `ui.task_latest` on the interface thread when the input changes.

```formula
ui.task_latest(&app.main.state, &app.project_read, work, done, job, load_project_job_free, urgent = true)
```

The slot and request share a ticket. The worker borrows the ticket and job data. It does not borrow the slot.
Trame checks the ticket before work and at delivery, so an already queued answer can lose its right to deliver.
Only the latest answer reaches `done`. Call `ui.task_cancel(&app.project_read)` before freeing the owner.
Do not copy a live slot. Cancellation can skip pending work. It does not interrupt a running call or undo a write.
Use `urgent` for visible results. It moves the job ahead of queued work.

For periodic checks, call `ui.task_pending(&app.project_read)` on the interface thread before submitting another read.
If it returns true, the slot still has work or an answer pending. Cancellation detaches the slot immediately.

To skip unchanged answers, pass a predicate to `ui.task_latest` as `deliver_if`.
The worker calls it with the job data after `work`. Read only data the job owns.
If the predicate returns false, `lost` disposes of the job without waking the window.
For example, the themes file watcher compares file timestamps and delivers only a new snapshot.

Inside a view, call `ui.view_task_latest(v, "preview", work, done, job, lost)` on a request change.
Use a fixed purpose per independent stream of answers. Closing the view cancels every purpose.
Detaching the view keeps delivery on its original owner. Reopening the same instance starts with fresh slots.

The job owns its input and result. Supply both callbacks. Exactly one runs: `done(data, 0)` on the interface thread
or `lost(data)` on the thread that discards the job. The latter must work before `work` starts and after it finishes.
Free only the job's resources there. Never read a closed view or application from `lost`.

## Share a read between views

Use one key for the same resource, revision, options and account. Use one purpose for the result a view needs.
The first request starts a job. Another request on the same state and key shares its answer.

```formula
ui.view_task_shared(v, "preview", key, decode, job, free_job, show_image, panel, urgent = true)
// Without a view, keep a Task_Slot and cancel it before freeing the listener:
ui.task_shared(state, &slot, key, decode, job, free_job, show_image, panel)
ui.task_cancel(&slot)
```

Give each call a separate job. The toolkit calls `free_job(data)` exactly once per input.
An unused duplicate is freed immediately. A dropped job can be freed on a worker. A release must never block.
Use the same worker and release procedure for every use of a key.

- In `decode(data: rawptr, read: ^ui.Shared_Read)`, check `ui.read_cancelled(read)` between expensive steps.
  The last subscriber to leave requests cancellation. A new request for that key can start immediately.
- In `show_image(user, result: rawptr)`, borrow the completed job on the interface thread.
  Take a reference or copy the data you keep. Never free the borrowed result.
- When a view closes, Trame removes its subscriptions. A callback can cancel a later subscriber before delivery.
  Refreshing from a callback starts another read. Completed results do not stay in a cache.

For a custom pool, pass a pointer to a zero-initialised `tasks.Priority` as `Add_Options.priority`.
Keep it alive until work starts or is discarded. Call `tasks.promote(&priority)` when the result becomes visible.
After eight urgent jobs the pool takes a waiting ordinary job, if available.

## Operations

Keep one `tasks.Operations` in the application. Views borrow its entries. Workers post updates to the owner thread.
Pass the attempt to the worker by value. Never pass a pointer into the registry.

```formula
attempt, ok := tasks.operation_begin(&ops, id, {
    kind = "file.copy", unit = "files", cancel_id = "copy.cancel", retry_id = "copy.retry",
})
// In the owner's progress callback:
_ = tasks.operation_progress(&ops, attempt, {completed = 35, total = 100})
// Only the first accepted completion triggers an announcement.
if tasks.operation_finish(&ops, attempt, .Succeeded, "Copied") { announce_copy() }
```

Check `ok` before queueing work. A duplicate ID cannot start another operation.
Use `tasks.operation_find(&ops, id)` to read the current snapshot. A missing ID returns nil.
Read `active` in start order and `recent` in completion order. Set `history_limit` to a positive count or use the default of 32.
Copy text you keep across updates. A missing total means unknown. A total of zero means no work.

If `tasks.operation_cancel(&ops, attempt)` returns true, signal the worker. The request does not determine the outcome.
Before irreversible work, report `committing = true`. The registry rejects subsequent cancellation requests.
If a failed or cancelled operation supports retry, call `tasks.operation_retry(&ops, attempt)`.
Use the returned attempt only on success. Verify partial output before skipping completed files.
When the application stops receiving updates, call `tasks.operations_destroy(&ops)`.

## The system's programs and dialogs

| Procedure | |
|---|---|
| `open(target, kind = .Path)` | opens a file or folder (`.Path`), a web address (`.Url`) or shows a file in its folder (`.Reveal`) with the system's program, on the chores: a launch can wait on the disk, the shell or D-Bus. `target` is copied |
| `file_dialog(s, kind, d, done, user, source = nil)` | a file dialog (`.Open`, `.Save`, `.Folder`; `d` a `platform.File_Dialog`, copied): the toolkit's browser, reading `source` (nil: the computer's files; docs/file-browser.md), built by the toolkit at each build; with `set_file_dialogs(s, .System)` and no source, the system's, on the chores: a modal loop (Windows) or another process (zenity, kdialog, the portal) that the interface's thread would wait for. `done(result, user)` comes at a next build of `s`; the result's paths are freed after it |

`platform.open_url`, `open_path`, `reveal_in_folder` and the `platform.*_dialog` procedures wait: they are for a
thread that may wait (a task's work).

## Finding what blocks

In a debug build (`TOOLKIT_BLOCKING_CHECK`, on with `-debug`), every procedure of the toolkit that waits on the system
(`platform` dialogs, opening, notifications, the clipboard read at once; `fsx` reads and writes; `config` files;
`desktop.theme_icon`, `desktop.open_with`; `setup.facts`) called on a thread that builds an interface says so on the
standard error, once per call site of the program:

```
toolkit: fsx.write_atomic on the interface's thread (<program>/prefs.fm:88): it can freeze the window; make it a task (ui.task)
```

`base.blocking_count()` counts them for the process, `base.blocking_count_here()` for this thread. `ui.begin_build` marks
its thread; a call before the first build (the start-up's reads) is not said.

A program's tests run with the check (`toolbox.formula_command` gives `--define TOOLKIT_BLOCKING_CHECK=true` to test builds),
and a `testkit/session` counts the calls made in its frames (`Session.blocking`): the test fails at its end when there
are any, so the CI finds a disk, process or D-Bus call in a build. What the test does between frames (its fixtures) is
not counted. A test of a step meant to wait (an install, a dialog of the system) says so with `session.allow_blocking(s)`.

What is read once a process is read before the first frame, and the frames read the kept value: the system's light or
dark (`platform.dark_mode_preferred`, read by `host_open`, then told by the portal), the person's folders
(`platform.known_folder_path`: `$HOME` waits on nothing, `user-dirs.dirs` is read once).

## trame:tasks: pools and jobs

After `add` or `submit` returns true, or `try_submit` returns `.Accepted`, the pool owns the work.
If the ready queue cannot grow, a worker can take the work directly from the submission ring or timer list.
The work runs once unless `stop` discards it.
If the pool refuses the work, the caller keeps the data and no callback runs.
Always call `stop` to release the pool.

`#import "trame:tasks"`. A `tasks.Pool` is a few threads; `ui.chores()` is one. A program makes its own for work of its
own order (a pool per connection; the pictures last asked for first).

| Procedure | |
|---|---|
| `start(p, Pool_Options)` | `threads` started now (0: none, see below), `grow` more while all are held for `stuck` (1 s), an added one ending after `extra_idle` (5 s) with nothing to do; `newest_first`; `clock` a test's clock |
| `add(p, work, data, Add_Options{after_ms, urgent, priority, on_drop})` | Queue work in arrival order or newest first. Give urgent work priority. Delay work with `after_ms`. If the pool stops or cannot allocate the queue entry, the call returns false. |
| `try_submit(p, work, data, Add_Options{urgent, priority, on_drop})` | Submit immediate work without locking or waking a worker on the caller's thread. Set `Pool_Options.submission_capacity` to enable it. Returns a `Submit_Result`. |
| `submit(p, work, data, options)` | Calls the same admission path as `try_submit`. Returns true only for `.Accepted`. |
| `submit_reserved(p, node)` | Submit a caller-owned `Reserved_Submission` without using ring capacity. True transfers the node to the pool. False leaves the node with the caller. |
| `Pool_Options.submission_capacity` | Maximum pending submissions. One idle worker checks the ring every 4 ms. A busy pool admits work when a worker becomes available. |
| `stop(p, lost = nil, bound = 0)` | Close the pool and join its workers. With `lost`, discard waiting work. Without `lost`, drain waiting work, including timers. A positive `bound` limits the worker wait. If it returns false, keep the pool and live job data for a later join. |
| `job_ask(p, &job, Add_Options{})` | a run of a `Job{work, data}`: asked while one waits, nothing more; asked while it runs, one more run after it |
| `job_busy(p, &job)` | a run waits or goes on |
| `counts(p) -> Counts`, `wait_rest(p, bound)` | for tests: how much waits and runs, how many threads; until it rests |

`try_submit` returns one of these results:

- `.Accepted`: the pool owns the work.
- `.Invalid`: the pool or the work is nil, or `after_ms` is nonzero.
- `.Closed`: the pool stopped accepting work, including when no requested worker starts.
- `.Disabled`: the pool has no submission ring or no configured workers.
- `.Full`: the ring has no space for another submission. Retry when a slot is available.

Keep an accepted reservation alive until its work or discard callback starts. Do not submit the same node again before then.
Use `reserved_available(p)` as a preliminary check. It cannot guarantee that the pool stays open until submission.

When stop discards accepted work, the pool calls `on_drop(data)` if supplied and `lost(data)` otherwise.
Exactly one runs. Work already taken by a worker still calls `work(data)`. With a drain, `work(data)` also runs for waiting work.
The first non-nil `lost` also applies to ring slots published after closure, even after a bounded stop returns false.
The stopping thread or a worker detaches the work and releases the pool lock before calling its discard callback.
The callback can inspect the pool or submit again. A closing pool refuses the new work.

A reader asked again and again (a folder read again each time it changes, a scan of every process) is a `Job`: its work
reads into a result of its own, then posts it (`ui.post`) or swaps it in under a lock of its own.
`job_ask` ignores `on_drop`. If stop discards a queued `Job`, it clears the queued flag and passes `^Job` to `lost`.

**A pool of no thread** (`threads = 0`) runs work at once on the thread that adds it, and timed work when `pump(p)` says,
by `Pool_Options.clock` (`poke(p)` after the test moves it): a test drives it in its own order and by its own clock.

Tests: `src/tasks/tasks_test.fm` (order, urgent and newest first, the test's clock, a job's merged asks, a held pool
that grows then shrinks, a stop that hands back what waits), `tests/post/task_test.fm` (a task's result on the
interface's thread; a task that ends after its State is destroyed; two apps in turn, each stops the chores, the
second's task answers; a chore that asks for more during the stop is refused).

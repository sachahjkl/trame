# Task ownership

The submission ring transfers ownership before a worker can grow the ready queue.
Keep each accepted item in its slot until the queue takes it or a worker takes it directly.
The watcher can move items but cannot run them. If allocation fails, it leaves the slot occupied.
Use the same rule for timers. A failed transfer must never require another allocation to recover.

An initial refusal has a different owner. The pool returns false and leaves the data with the caller.
The UI wrapper already owns the disposal callback at that point. It must call it once on refusal.
A posted answer and a discarded answer are mutually exclusive. Release ticket and box references on both paths.

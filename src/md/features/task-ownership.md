# Task ownership

The submission ring transfers ownership before a worker can grow the ready queue.
Keep each accepted item in its slot until the queue takes it or a worker takes it directly.
The watcher can move items but cannot run them. If allocation fails, it leaves the slot occupied.
Use the same rule for timers. A failed transfer must never require another allocation to recover.

An initial refusal has a different owner. The pool returns false and leaves the data with the caller.
The UI wrapper already owns the disposal callback at that point. It must call it once on refusal.
A posted answer and a discarded answer are mutually exclusive. Release ticket and box references on both paths.

Reserve storage before admitting work that owes an answer. Tasks carry their own queue node.
A producer outside the pool can reserve a reply and release the link once the reply holds its own reference.
Reserving touches only the link and does not check the lifetime of the State.
The producer consumes the reservation by posting the answer or releasing it unused.
After admission, saturation and allocation failures cannot discard an answer. Closing the destination can discard it.
Task cancellation and a rejected delivery predicate also dispose of the answer.

Use the post queue's ordered spill list for preallocated nodes that cannot use the ring safely.
In particular, the Drop_Oldest ring must never contain a guaranteed answer.
While a spill is pending, subsequent posts use that same list to preserve posting order.
The same wake and drain budget apply to both storage paths.
Keep allocation, callbacks and freeing out of the spill critical section.
After publishing a node, the producer no longer owns it. The recipient can drain or destroy it immediately.

An owner-thread continuation needs a separate admission boundary. Import and export advance one batch per build
without sending empty jobs to the pool. Stage these replies until the next outer drain, then splice them into the
spill list in one operation. This keeps both the ring and spill loops from consuming a continuation they just
accepted. It also keeps a synchronous wake or nested drain from advancing the continuation early.
Only the State's owner stages replies. Discard must still release staged replies after the owner hands off the State.
Once the queue closes, continuations dispose of their data rather than advancing work.

Keep the State alive until an active post finishes accessing its queue.
Count active posts without holding the box lock while a post waits for space or invokes a callback.
When the State closes, release producers waiting for space before waiting for active posts.
Admission only means that the queue took ownership. Closing can still discard a queued reply before delivery.
Discard on a worker while the State and its fonts still exist. Font preparation and text measurement release
their wait counts from the loss callback. Moving the queue past State destruction can deadlock that destruction.
Disconnect linked producers and wait for active publications before discarding. Leave shared read subscriptions
and native window hooks for the interface thread.

# Task ownership in a pool

A worker that publishes a result outside the post queue must still wake its State. Another worker can hold
the link lock just to check the destination. That check will never wake the State. Enter the same counted
publication section as a reply, then release the lock before invoking the wake callback. A full ring already
has work to drain. Closing the destination prevents new publications and waits for existing ones to leave.

A wake in the ring has no application payload. Reserve the null procedure for that marker and reject null
procedures from ordinary posts. Draining or discarding a marker still counts it against the queue statistics.
The marker uses one budget entry and calls neither a delivery callback nor the application loss callback.
This keeps empty application callbacks and null application payloads distinct from internal wakes.

Each accepted `add` or `submit` carries its own discard callback with its work and data. A pool can hold tasks from
unrelated producers. A pool-wide callback cannot know the type of every payload. A refusal transfers no ownership.

`try_submit` separates ring saturation from closure, disabled submission and invalid arguments. Only saturation
means the caller can retry the same request on the same pool when space becomes available. `submit` uses the same
admission path and reports only whether ownership transferred.

A task keeps its callback as it moves between the submission ring, the timer list and the ready queue. Taking it
directly on allocation failure has the same effect as taking it from the ready queue: work owns the data.

A stop with a fallback discards unstarted tasks. It uses the callback on the task if present and the fallback otherwise.
It also discards published ring entries without waiting for a busy worker. A producer that reserved a slot before
closure can still publish it. The workers retain the discard policy for that slot even if the bounded stop returns
and a later stop joins them. Without a fallback, stop drains the work. Neither mode interrupts work already taken.

`job_ask` coalesces requests for a caller-owned `Job`. It does not accept a per-task discard callback: the scheduled
item contains the job record, and a merged request has no item or payload of its own. Discard clears the queued flag
before it passes the job record to the fallback. The caller can then reuse the job.

## Reentrant delivery

Take only the next spilled message before calling its handler. A handler can drain the queue again or discard
the remaining replies. A private batch hides earlier messages from that nested drain and keeps reservations
past disposal. Keep the remaining messages in the queue and release the spill lock before calling out.
Only the outer drain admits staged continuations.

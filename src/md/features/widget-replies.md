# Widget replies

A panel, a clipboard read, a shell menu query and a palette question each have one terminal response.
Allocate the response and its queue node before the widget starts waiting. A refused start releases both.
An immediate palette answer bypasses the queue and releases the reservation on the interface thread.
An asynchronous answer consumes the reservation, even when the recipient has closed.
Keep the serial check separate: a queued answer can reach a live widget after the user changes its request.

The file tree streams partial matches. If it cannot reserve a partial reply, keep those matches in the worker's
final result. Set the search flag only after the queue accepts the job.

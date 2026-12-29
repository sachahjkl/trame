# DevTools encoder admission

The interface thread admits captures before shutdown starts. Count a worker before launching it because it
can finish before the launcher returns. On refusal, undo that count. Otherwise shutdown waits for a worker
that never started. Formula copies the job into the thread payload, so no separate job allocation is necessary.

Keep screenshot requests in the server until admission succeeds. On refusal, discard the pixels and retry
the same rectangle through the normal capture loop. A stopped server can release the pending requests.
For a screencast, restore the ready phase and retry the same frame number. No client can acknowledge an unsent frame.

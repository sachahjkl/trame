# Acknowledge a published request

The transport knows that it received a complete envelope. Only the application knows that it decoded
the request and published an owned copy. A checked handler must make that decision before returning.

An application refusal ends this exchange. Keep it separate from a closing endpoint, which the sender
can retry during startup. The sender retains the request unless it receives an acceptance.
The reply does not prove that the interface has already opened the document.

## Close admission before draining requests

Classeur closes admission before its final save. The shutdown worker waits for the server, then drains the
requests that the handler published. The server keeps the name until the final stop consumes it.

The caller keeps the server alive from `serve_closing_begin` until every `serve_closing_wait` returns.
Only then can it call `serve_stop_begin`. The wait does not transfer ownership or run the stop hook.
It can return immediately if the server is nil or closing already completed. Do not call it from the
interface thread, the server thread or while holding a resource that the handler needs.

The server phase is also the wait word. The server publishes the closed phase after the active handler and
`owner_closing` finish. An acquire read of that phase makes those writes visible to the shutdown worker.
The wait sleeps only while the phase is closing, so completion before sleep cannot lose a wake.
If the caller stops directly during closing, the stop phase takes priority over closing completion.

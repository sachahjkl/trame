# Acknowledge a published request

The transport knows that it received a complete envelope. Only the application knows that it decoded
the request and published an owned copy. A checked handler must make that decision before returning.

An application refusal ends this exchange. Keep it separate from a closing endpoint, which the sender
can retry during startup. The sender retains the request unless it receives an acceptance.
The reply does not prove that the interface has already opened the document.

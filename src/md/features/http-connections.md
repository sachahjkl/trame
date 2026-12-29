# Connections reused by `trame:http`'s requests

The Linux trust store belongs to the process. A mutex protects its first load. All requests read the same immutable
store after that, including requests that do not reuse a connection.

On macOS, use the libcurl in the system library directory. The worker loads it on the first request.
This keeps certificate validation in the system's HTTP stack and adds no library to the app bundle.
Each worker takes exclusive use of an easy handle. Reset its options before returning it to the pool.
An event stream holds its own handle.

Let libcurl resolve redirect targets, but start each hop explicitly. Older system libcurl versions keep custom methods
across redirects. The explicit hop also checks the scheme and removes credentials when the origin changes.
Intermediate headers and bodies never reach the caller. A header or body callback can stop an incomplete transfer.
Only a recorded callback stop is a successful early end. A transport failure remains an error.

macOS WebSockets return `.No_Client`. The current Linux socket depends on Linux system calls.
The HTTP port does not depend on Apple's libcurl build exposing its optional WebSocket API.

`http.request` and `http.get` keep their connections open and reuse them for the next request to the same server. Each
request made its own connection before (0.287.0 to 0.288.1): libcurl's easy handle was made and cleaned per request,
and WinHTTP's session was opened and closed per request, and each one holds its connection cache. opencode native moved
from ureq (a connection pool) to `trame:http` in its 0.63.0, and a remote server behind a TLS tunnel became slow: a TCP
connection and a TLS handshake per request, dozens of requests per screen.

## Decisions

- **One pool for the process, and no client object.** Every `request` reuses connections; a program changes nothing.
  `http.Client`, kept by the program and given to each call, was refused: every program wants reuse, and a program
  that forgets its client gets the old cost again. No request needs to be kept apart from another one: no cookie is
  kept, and each request gives its own headers.
- **macOS: a stack of idle easy handles, one thread per handle at a time.** A request takes an idle handle that last
  spoke to the same origin (scheme, host and port), else it makes a new one. After the request, `curl_easy_reset` clears
  the options and keeps the connections, and the handle goes back to the stack. The number of connections to one server
  is then the number of requests to it that run at the same time.
- **Refused on macOS: libcurl's share interface with `CURL_LOCK_DATA_CONNECT`.** Its documentation says that sharing
  connections between concurrent threads is not supported. A handle per request in flight needs no lock around libcurl.
- **Bounded idle connections.** Linux keeps idle Formula connections. macOS keeps idle libcurl handles.
  At most `POOL_IDLE` entries wait in either pool. A full pool closes the oldest entry.
- **Windows: one WinHTTP session for the process.** WinHTTP pools the connections of a session by server.
  `WinHttpConnect` and `WinHttpOpenRequest` stay per request: they make no connection. The time limits go on the
  request handle, and a request's `user_agent` goes as its `User-Agent` header (the session's agent is `tk_http`).
- **Keep-alive is the default of both clients** (HTTP/1.1). A reused connection that the server or a tunnel closed
  while it was idle is detected by the client, which connects again for that request.
- **An event stream and a WebSocket keep a connection of their own.** They hold it for their whole life, and the
  pool's connections are for requests that end.

## Subtle points

- The origin match makes the reuse independent of the order in which threads return handles. Without it, a request
  takes the handle that another thread returned last, which holds a connection to another server.
- `curl_easy_reset` runs when the handle goes back to the stack. The handle then holds no pointer to the request's
  buffers, its header list or its sink.
- A request whose answer is larger than `max_bytes` ends with its connection closed by the client. The next request
  connects again.

## The test

`connection_test.fm`: a server on the loopback that keeps its connections open and counts the sockets it accepts.
Five requests in a row open one connection. Four threads that make five requests each open four connections at most.

The HTTP fixtures share a loopback listener with a stop flag. Readiness waits recheck the flag within a bounded interval.
The listener is nonblocking because readiness does not guarantee that an accept will succeed. Join the acceptor before
closing the listener. Closing it from another thread does not reliably wake a waiting operation on Darwin.

The worker that handles a connection closes it. Bound reads and writes so a stalled peer cannot prevent teardown.
Keep the fixture's silence limit above the live-stream test's client timeout. The fixture must not close early and hide
a client that waits for the server to end the stream.

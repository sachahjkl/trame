# WebSockets on macOS

On macOS 13 and later, `trame:http` uses Network.framework for `wss://`. Apple verifies the URL host and the certificate chain against the system trust store.
Trame supplies no certificate and does not change the trust policy. A TLS failure returns `.Unreachable`.

Call `ws_connect`, `ws_recv`, `ws_send` and `ws_close` on workers. `ws_stop` can interrupt a pending operation from another thread.
The existing plain TCP transport still accepts `ws://127.0.0.1` for local tools.

- `Request.connect_timeout` bounds DNS, TCP and TLS. `Request.timeout` bounds the complete handshake and each send.
- The HTTP/1.1 upgrade uses the request headers and user agent. It does not follow redirects or negotiate compression.
- A receive timeout leaves the socket open and preserves any partial message. A timeout after a write starts closes the socket.
- The frame parser joins fragments, answers pings and checks `Request.max_bytes`. A peer close returns its code and reason before later calls return `.Closed`.

The WSS transport opens a direct connection. It does not perform an HTTP proxy tunnel.
Use ASCII DNS names, including Punycode for international names, or IP literals. Put IPv6 literals in brackets.
Link `Network` if you link Trame's Darwin objects manually.

The `darwin_wss_*` tests use synthetic messages and a plaintext loopback peer.
They check that the client sends no HTTP upgrade to that peer. No test adds a certificate or contacts a remote host.
The tests do not establish a successful connection to a server with a trusted certificate.

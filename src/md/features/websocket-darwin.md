# Secure WebSockets on macOS

Trame already owns the HTTP upgrade and WebSocket framing. Keep them over a Network.framework TLS byte stream so headers, upgrade checks, fragmentation and close codes follow the same path as the local TCP transport.

Use the URL host as the Network.framework endpoint. Production uses the system's TLS configuration and trust evaluation. The HTTP upgrade starts only after the TLS connection is ready.

Keep one receive in flight. A timed-out worker wait does not cancel the receive or discard its bytes. The next wait takes the same result. A failed write can leave a partial frame on the wire, so close the transport after a write timeout.

The worker owns the connection. Native asynchronous blocks retain a separate completion state. Stopping the socket wakes readers and writers and cancels the connection. Late native completions do not read the public socket.

Test the TLS boundary on a loopback listener with a temporary certificate chain. A test build can set the anchor for one connection. Evaluate the trust object from Network.framework with its TLS server name policy intact. Keep the fixture identity in memory and leave the trust store untouched.

The trusted connection must finish the HTTP upgrade with status 101 and the offered subprotocol, then deliver a WebSocket frame. The same server identity must fail before HTTP if its anchor is absent or the URL host does not match the certificate. Keep the plaintext peer test to catch accidental cleartext upgrades.

The fixture uses separate CA and server subjects. Its dispatch callback owns the scratch space for parsing and formatting HTTP because it runs on a native thread. Record TLS, HTTP and frame progress separately so a test failure identifies the stalled step.

# Secure WebSockets on macOS

Trame already owns the HTTP upgrade and WebSocket framing. Keep them over a Network.framework TLS byte stream so headers, upgrade checks, fragmentation and close codes follow the same path as the local TCP transport.

Use the URL host as the Network.framework endpoint. Keep the system's TLS configuration and trust evaluation. Do not install a verification callback or change the trust store. The HTTP upgrade starts only after the TLS connection is ready.

Keep one receive in flight. A timed-out worker wait does not cancel the receive or discard its bytes. The next wait takes the same result. A failed write can leave a partial frame on the wire, so close the transport after a write timeout.

The worker owns the connection. Native asynchronous blocks retain a separate completion state. Stopping the socket wakes readers and writers and cancels the connection. Late native completions do not read the public socket.

Test completion and framing with synthetic input. Test the TLS boundary against a loopback peer that cannot complete a TLS handshake. A successful trusted TLS handshake requires a separate environment with a suitable certificate.

type: Changed

**Pure-Formula HTTP and WebSocket client on Linux**: replaced libcurl `dlopen` in `trame:http` with Formula's `std:net/http` DNS resolution, non-blocking sockets, `std:net/tls` TLS 1.3, `std:compress` gzip/deflate decoding, and a native keep-alive connection pool.

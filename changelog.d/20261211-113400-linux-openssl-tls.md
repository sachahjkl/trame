type: Fixed

**Linux HTTPS and WSS connections work with standard RSA and ECDSA certificates.** On Linux, `trame:http` now uses the system OpenSSL (`libssl.so.3` / `libssl.so.1.1`) via `dlopen` with full OS CA verification, SNI, and ALPN, falling back to `std:net/tls` when OpenSSL is absent.

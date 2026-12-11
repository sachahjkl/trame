type: Fixed

**Wayland clipboard self-paste (`ext-data-control` / `zwlr-data-control`)**: Fixed `platform.clipboard_request` and foreign-owner checks on Wayland to use `wl_owns_clipboard()` instead of `wlc.data_source`, so pasting text copied inside the same process works when publishing via data-control protocols, and added `UTF8_STRING` as a Wayland text MIME fallback.

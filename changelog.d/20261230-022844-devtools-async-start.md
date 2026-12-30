type: Added

**Asynchronous DevTools startup.** Prepare the server on a worker and submit startup from the interface thread without waiting or allocating. Read the startup phase until the loopback endpoint is ready.

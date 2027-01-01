type: Fixed

**Final saves during shutdown**: `platform.shutdown_begin` reserves the worker before native teardown.
Later phases reuse it to save data after the last window closes.

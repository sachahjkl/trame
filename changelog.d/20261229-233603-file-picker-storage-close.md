type: Added

**File picker persistence at shutdown.** Call `ui.file_pickers_destroy_begin` before closing the window to flush remembered picker settings on a worker after native teardown.

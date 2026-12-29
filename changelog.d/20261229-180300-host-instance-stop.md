type: Added

**Stop instance delivery without blocking the window.** Call `host.instance_stop_begin` and check `host.instance_stop_done` before closing the Host. A hidden window can still receive launches through its post queue.

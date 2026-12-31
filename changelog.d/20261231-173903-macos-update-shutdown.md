type: Fixed

**Mac update shutdown**: the shutdown worker waits for active placement to finish its cleanup. If the updater cannot confirm that the disk image detached, it keeps the private work directory.

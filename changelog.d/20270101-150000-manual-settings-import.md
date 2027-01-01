type: Fixed

**Manual settings import**: Large files are prepared off the interface thread and applied in batches. An entry over 128 KiB is reported before any setting changes.
Choice checks use the same frame budget. Leaving Settings or editing a setting during import stops the remaining rows.

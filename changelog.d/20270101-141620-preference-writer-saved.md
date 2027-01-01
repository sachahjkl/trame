type: Fixed

**Preference writer retries failed saves at shutdown.** With write authority, it retries the latest failed version once. An optional callback receives the exact bytes after each successful write.

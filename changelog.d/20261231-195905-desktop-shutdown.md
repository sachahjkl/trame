type: Added

**Desktop shutdown**: Use `platform.is_main_thread()` to identify the main thread.
On Linux and Windows, `platform.run_shutdown` keeps native events flowing while a worker finishes.
On Windows, `platform.wait_for_shutdown` can time out without ending the process.

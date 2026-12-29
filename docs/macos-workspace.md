# macOS folders, Finder and Trash

Call the workspace functions from a worker. They can wait for macOS or access the disk.
They do not require a Trame window.

- `platform.known_folder_path` returns the macOS path for the requested folder. `.Videos` maps to Movies.
  An empty result means there is no path. Free the result with the allocator passed to the function.
- `platform.open_url` opens a URL with its default handler. Pass a URL with a scheme, such as `https:` or `mailto:`.
- `platform.open_path` opens a local file or folder with its default handler. Pass a file path without URL escaping.
- `platform.reveal_in_folder` selects the local file or folder in Finder.
- `platform.move_to_trash` moves the item to the system Trash. Keep the returned path for undo.
  A successful move with an empty result has no undo path. The function never deletes an item on failure.
- `platform.put_back` restores the item to its original path. It returns `false` if that path is already occupied.

The native open, save and folder panels return `.Unsupported`. Use the Trame file browser for file selection.

On a Mac with a writable Trash, enable `TRAME_TEST_NATIVE_TRASH=true` when building the `src/platform` tests.
The round-trip test uses temporary files. It does not open Finder or another app.

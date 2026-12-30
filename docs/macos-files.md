# Files and clipboard on macOS

## Finder documents

Parse command arguments in the application. Trame registers `NSTreatUnknownArgumentsAsOpen` as false for this process.
An explicit Finder request for a path already on the command line still reaches the window.

Declare the document types in the application's `Info.plist` so Finder can offer the app for those files.
The AppKit delegate copies the paths from each open request.
If you drive the platform loop directly, call `platform.darwin_set_document_owner(w, true)` on the AppKit thread.
Register only a live window that consumes Finder documents. The call has no effect on other systems.
Trame prefers an eligible key window, then an eligible resident window, then another document owner.
An owner can receive a batch while minimized. If no owner is eligible, requests stay queued.

Use `platform.open_batch_pending(w)` to check whether the window has a Finder batch.
After polling, call `platform.take_open_batch(w)` to move the oldest `Open_Batch` to the caller.
An empty `paths` slice means no batch is ready. Both calls report no batch on other systems.

The batch owns its paths. Moving the batch does not copy or allocate storage.
Call `platform.open_batch_destroy(&batch)` to release its storage and clear the batch.
A worker can destroy the batch after the window closes. Do not free its individual path views.
Call `platform.darwin_set_document_owner(w, false)` to stop receiving Finder batches.
Closing the window also unregisters it. The next owner can take any unclaimed batch in arrival order.
If you cancel a close, register the window again to receive new batches.

Use `platform.take_open_documents(w, allocator)` if you need separate allocations for each path.
Free each path with `memory.free(path, allocator)`. Then free the slice with the same allocator.
Finder opens do not enter the drag event queue.

Finder, drops, the clipboard and workspace operations return absolute file paths in the form supplied by Foundation.
Foundation can decompose Unicode characters. Pass these paths to file operations as returned.
A path can refer to the same file even when its UTF-8 bytes differ from the original spelling.

## SMB and NFS shares

Use `trame:location` on a worker. `shares`, `share_root`, `display` and network `resolve` read the cached Darwin mount table.
They do not contact servers, check file existence or search `/Volumes`. A share mounted elsewhere works the same way.
Local disks and other filesystems stop the search at their mount points.

On macOS, use `location.mount_table()` when Storage and Network need the same records.
Call it on a worker. It returns `(records: []darwin.File_System_Status, ok: bool)` from `std:sys/darwin`.
If `ok` is false, discard the result. The worker retries a full buffer and refuses an incomplete table.
The slice borrows `context.temp_allocator`. Read disk flags and identifiers before resetting that allocator.
Keep hidden and local records for disk checks. Never log the raw table or send it to the interface.

On the same worker, call `location.shares_from_mounts(records, allocator)` with the complete slice.
It reads no files and makes no second mount query. It returns `[]location.Share` in the supplied allocator.
Both `shares` and `shares_from_mounts` omit mounts marked `MNT_DONTBROWSE`.
An explicit path or URI still reaches a hidden share. A parent share cannot cross into it.
The default is `context.allocator`. Keep that allocator alive until `location.shares_destroy(list, allocator)`.
A truncated mount point invalidates the share list. A truncated source hides the share but preserves its mount boundary.

- `resolve` accepts paths, `file:///path` and `file://localhost/path` without reading the table.
- For SMB, use `smb://[account@]host[:port]/share[/path]`. For NFS, use `nfs://host/export[/path]`. Put IPv6 addresses in brackets.
- Scheme and host comparisons ignore ASCII case. Account, explicit port and decoded path components must match.
  An omitted account can select a unique account. A missing port does not match an explicit port.
  A nested export takes precedence. The adapter rejects ambiguous matches, traversal and embedded passwords.
- `display` returns a URI under a recognized mount. Otherwise it returns the path.
  `share_root` returns the local mount point and its URI. Cache both when reading a folder.
  Use `Share.label` or `share_label` for labels. URIs can include the account. Release the list with `shares_destroy`.

If `resolve` returns `.Not_Mounted` and the user requested a connection, call `mount` on a worker.
NetFS mounts the SMB share root. For an unmounted NFS server, supply the export itself.
NetAuth handles authentication. If the user cancels or the server refuses access, `mount` returns `false` with a reason.
The application cannot cancel a pending system dialog through this API.
After success, call `resolve` again for the original address.
If the table is unavailable or the identity is ambiguous, `resolve` returns `.Unsupported`.
On the interface thread, network resolution and mounting fail, `shares` is empty and `display` keeps the path.

The Apple Silicon tests use private mount records and a read-only check of the local root.
They never connect to a server or open the authentication dialog.

## Drag and clipboard

Use the [drop target and drag source API](dragdrop.md) on the AppKit thread. Incoming drags deliver absolute paths and positions in client pixels.
Outgoing drags use the left-button gesture and display a document icon.
Each file keeps its own item. Text, HTML, PNG and private data can accompany the files or travel without them.
If the payload includes both files and a web link, AppKit gets a separate URL item with its title.
File promises are unsupported.

Use [the clipboard API](clipboard.md) on the AppKit thread. A queued copy or paste runs during the next poll.
NSPasteboard stores text, HTML, PNG and file URLs. The backend also reads JPEG, BMP and TIFF.
The cut flag is private to Trame; Finder file lists have copy semantics through this API.
An offscreen window uses the in-memory clipboard. A native window that enables `clipboard_watch` checks the change count every 250 ms.

## Checks on Apple Silicon

Run the windowless platform tests on the macOS runner:

```sh
mkdir -p build
formula build --test --target darwin --emit obj --collection trame=src --collection vendor=vendor src/platform -o build/platform-tests.o
clang -arch arm64 build/platform-tests.o -framework AppKit -framework QuartzCore -lobjc -o build/platform-tests
./build/platform-tests
```

Use `FORMULA_TEST_FILTER=darwin_finder_` for Finder tests without a desktop.
The tests cover owner selection, revoked owners, batch order, allocation counts, window close and worker cleanup.
They also cover drag effects and refusal, outgoing drag formats on a unique pasteboard, and deferred clipboard commands.
The unique pasteboard tests do not write to the general clipboard and do not open a window.

### Native drag between two windows

The `macos-26` job runs `darwin_desktop_file_drag_between_windows` through `trame desktop_tests appkit`.
The test posts mouse events to WindowServer in the runner's desktop session.
The source calls `drag_start`. The test checks the path received on enter and drop and reads the temporary file through it.
The source must report `.Copy`. A 12-second deadline bounds the test even if AppKit stops returning events.

Run this test only on an isolated Apple Silicon desktop:

```sh
mkdir -p build
formula build --test --emit obj -D TRAME_DARWIN_DESKTOP_TEST=true --threads 2 --target darwin --collection trame=src --collection vendor=vendor src/platform -o build/platform-desktop-tests.o
clang -arch arm64 build/platform-desktop-tests.o -framework AppKit -framework CoreFoundation -framework CoreGraphics -framework QuartzCore -lobjc -o build/platform-desktop-tests
FORMULA_TEST_FILTER=darwin_desktop_file_drag_between_windows ./build/platform-desktop-tests
```

If macOS denies event posting, the test reports `BLOCKED`. It does not request Accessibility access.
If macOS accepts posting but does not deliver the events, the test reports the missing input or the timeout.

### Finder and clipboard interoperability

Run the following checks on an isolated macOS desktop with a packaged consumer of the Finder and drag APIs.
Use two test files with spaces and non-ASCII characters in their names.

1. Quit the app. Open both files from Finder in one action. Check that the registered window gets one batch with both paths.
2. Open one file while a second registered window is key. Check that only that window receives it.
3. Drag both files from Finder onto an enabled target. Check the hover positions and confirm that the drop returns both paths.
4. Repeat on a target that refuses the drop. Check for `Drop_Leave` without `Drop`.
5. Drag files from the app to a different folder in Finder with copy enabled. Check that the copies exist and the source reports `.Copy`.
6. Cancel an outgoing drag with Escape. Check for a nil effect and start another drag.
7. Copy text and files from Finder or another app. Paste into the app and back into another app. Check Unicode text and both paths.
8. Change the general clipboard in another app while the Trame window is idle. Check that `clipboard_changed` reports the change once.

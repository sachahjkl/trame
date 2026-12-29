# Open with on macOS

On macOS 13 and later, `desktop.handlers_for_file` returns the applications associated with a file.
NSWorkspace supplies the default, which appears first. For a file that has yet to be written, the lookup uses its filename extension.
Use `desktop.handlers_destroy` to release the list. Use `desktop.handler_icon` to load a listed application's icon.

Call `desktop.open_with(path, handler.id)` after the caller has written the document. Use the ID from the list as supplied.
The ID identifies an application bundle path, so two installed copies of an application can have distinct IDs.
The backend validates the bundle and sends one document to it. It does not substitute a different copy or the default application.
The call returns false if the document or application is unavailable, the request fails, or the completion does not arrive within ten seconds.
The time limit does not cancel a request already sent to macOS.

Perform the lookup, icon read and open on a worker. `ui.Open_With`, Papier and Classeur already call these operations from workers.
Choose **Choose an application…** to select a `.app` bundle in a native panel. It can be outside the associated list.
The panel does not change the default association.

Run the `darwin_open_with_` tests in `src/desktop` on Apple Silicon. They use synthetic file URLs and a substitute for the open request.
They check handler order, exact bundle selection, failure and late completion without opening a window or launching an application.

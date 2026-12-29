# Outgoing drag data on Darwin

Papier already prepares text, HTML, image bytes and file paths on its reader thread. AppKit gets the prepared data.
It does not open files or make temporary documents to turn text into a file drag.

Use the clipboard's pasteboard item builder for file URLs, text and HTML. The result is a list of writers.
Each file keeps its own writer. The first writer carries the other representations, including PNG alongside a file.
If the payload also has a web link, give it a separate writer so a URL reader cannot mistake it for the first file.
If there are no files, one writer carries the whole payload.

Use the native URL and title types for links and copy the supplied PNG bytes as-is.
Pack custom MIME entries in one private pasteboard type, using the shared drag codec to preserve names and bytes.

Give the writers directly to the existing AppKit drag session. Never write to the general clipboard.
Keep the existing gesture checks and event pump. The incoming drag backend remains limited to file URLs.

## Prepared file drags

Build the pasteboard writers and unattached `NSDraggingItem` objects on the worker. Give each path its own item
so Finder sees the whole batch. If one path cannot become a file URL, discard the whole batch.
Retain the native array across the worker's autorelease pool. The array owns the items, which own the writers.

On the main thread, position one generic drag image on the first item. The other items carry file URLs without
images. Give every item a nonempty frame on the worker. AppKit converts even invisible items to window coordinates
and raises an exception for an empty frame. Trame does not traverse the source batch at start. AppKit still processes the items when it
creates its native session. A Trame destination still reads the drop through AppKit.

Start the session with the source view's live left-button event. Refuse a released button even if its release
event is still in the queue. The caller checks that the original gesture and selection still match before start.
Transfer the native objects to the main thread for one use. The caller keeps them alive through the end callback
and releases them on a worker after start returns. A pasteboard writer can bind to only one pasteboard.

A scripted drag needs no native gesture. It reports the supplied preview size and offset and uses the same
effect callbacks as `drag_start`. The worker prepares separate packed paths for the scripted destination.
Only a completed drop transfers these paths. The destination can keep them after the prepared drag is destroyed.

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

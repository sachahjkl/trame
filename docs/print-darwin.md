# Printing on macOS

On macOS 13 or later, `platform.print_image` and `platform.print_document` show the system print panel.
Call them on a worker after the user asks to print. Pass the window that owns the print panel.
If the owner is `nil`, Trame uses a registered window. If none exists, the call fails.

The main thread presents the sheet and collects the printer settings. The calling worker draws and submits the job.
If the user dismisses the sheet or closes its owner before submission, the call returns `.Cancelled`.
If the owner closes while AppKit opens the sheet, Trame dismisses the sheet as soon as it attaches.
`.Printed` means the print system accepted the job. A drawing or submission error returns `.Failed`.

PrintCore calls have no time limit. Closing a window cannot interrupt a native call already in progress.
Keep the image, the document callbacks and their data alive until the worker returns.
If the window must close first, give the worker its own copy or a retained snapshot.

## Queue a job before closing a window

On the main thread, capture `id := platform.darwin_file_panel_owner(w)` before submitting work.
If `id` is zero, cancel the request. Pass the number to the worker.
Call `platform.print_image_for(id, title, rgba, size)` or `platform.print_document_for(id, doc)` there.
If the identity expired, the call returns `.Cancelled`. Cancelling a window close gives the window a new identity.
During [shutdown](shutdown-darwin.md), call `platform.darwin_close_panels(w)` on the main thread to retire a hidden window's identity.

## Pictures and documents

`print_image` takes one image in straight RGBA. It keeps 96 pixels per inch unless the image must shrink to fit the printable area.
`print_document` handles the page range and copies from the panel. It uses the chosen paper size and orientation.
Each page keeps its proportions and fits within the printable area. Trame centres it on the sheet when the margins allow.

Provide `page_size` and `render` for a document. The calling worker calls `render` for each selected page in bands of rows.
`render` receives the full page's pixel size and a buffer for exactly those rows. Each band starts white.
Render the visible layers into straight RGBA. Trame flattens alpha over white.
The worker uses the selected printer resolution when available. It uses 300 dpi when the printer does not report one.
The macOS backend uses the callbacks even when `Print_Document.pdf` is set.

The synthetic tests do not show a print panel or submit a job.

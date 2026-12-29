# Printing on macOS

The worker calls `print_image` or `print_document` after the user asks to print. AppKit presents the print panel on the main thread.
Use a sheet so the main event loop can continue. Spool through PrintCore on the worker only after the user accepts.

Use the registered window identity for the whole job. A close request retires that identity even if the application keeps the window open.
Capture the identity on the interface thread before handing work to another thread. Only the registry can turn
that identity back into a window during admission. A replacement at the same address must never receive the old sheet.
The worker owns its image or document snapshot until PrintCore returns. A native call cannot be interrupted safely.
Closing the owner cancels a queued or visible sheet. Ignore late replies by request number.
AppKit can close the owner inside the call that attaches the sheet. Keep setup active until Trame retains the attached sheet.
If the owner closed during setup, cancel that sheet immediately. A synchronous reply can already have released the worker.
After the native call, look up the request by number and panel before accessing the job again.
The worker checks the same identity between native calls and render bands. Abort a job that has not been submitted if the owner closes.

Use the approved printer settings, range, paper, orientation and copies. Read the hardware's printable area and centre the content on the sheet when it fits.
Keep an image at 96 pixels per inch unless it must shrink.
Use the document's page and render callbacks on the calling worker so only the application's chosen layers reach the printer.
Render at the selected resolution with a bounded band buffer. Start every band white and composite straight alpha over paper.

Tests simulate settings, ownership and band output. They do not open a print panel or submit a job.

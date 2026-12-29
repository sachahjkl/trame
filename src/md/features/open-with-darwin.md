# Open with on macOS

Papier lists handlers before it writes a clipboard entry to a file. Classeur lists handlers for a document that already exists.
Use the document URL for an existing file and the filename extension for a file that has yet to be written.
Ask NSWorkspace for the associated applications and the default. Keep the default first and order the remaining names for the menu.

Identify each application by its local bundle URL. A bundle identifier or display name can refer to more than one installed copy.
Validate the selected bundle before opening. Give NSWorkspace one document URL and the exact application URL.
If the selected application is absent or the request fails, return failure. Never retry with the default application.

Keep association lookups, icon reads and open requests on workers. Wait for the open completion with a bound.
The completion can outlive that wait. It must not refer to the caller's stack or call application code.
Only the selected application receives the document. Listing associations does not open the document or any application.

The macOS submenu also offers the native file panel for selecting a `.app` bundle outside the associated list.
Wait for this panel on a dedicated worker. Use the existing choice callback so Papier can write the document before opening it.
Keep the panel owner identity across worker startup so a closed window does not transfer the pending panel to another window.
The panel does not change default associations.
Test against synthetic association results and open completions. Never send a launch request to the user's workspace in a test.

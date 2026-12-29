# Embedded WebKit views on Darwin

Tower can move an existing preview between windows. The native view therefore owns its navigation and data store independently of its parent.
Attach it to a Trame content view and convert client pixels to AppKit points. Hiding keeps its viewport size and does not reload the page.

Use a nonpersistent WebKit data store for each view. Install no script message handler, host object, or trust override.
Accept web URLs and `about:blank`. For a local file, grant WebKit read access only to that file.
Use WebKit's navigation and file policy for actions inside the page. A snapshot belongs to that WKWebView's viewport.

Each navigation gets an ID. Observe URL and title changes separately because an in-page change can occur without a new navigation.
Report native errors to the caller. Serialize valid script results as JSON and encode a view snapshot as PNG.

WebKit's completion block keeps a view token, a request ID and a document generation. It does not keep a caller pointer.
On close, remove the token before stopping or releasing WebKit. Later callbacks cannot reach the caller or a replacement view.
If another navigation invalidates a request, complete it with the original ID and an error.
All ownership changes and callbacks run on the AppKit thread. The caller copies result bytes before the callback returns.

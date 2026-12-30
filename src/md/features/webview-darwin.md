# Embedded WebKit views on Darwin

Tower can move an existing preview between windows. The native view therefore owns its navigation and data store independently of its parent.
Attach it to a Trame content view and convert client pixels to AppKit points. Hiding keeps its viewport size and does not reload the page.

Use a nonpersistent WebKit data store for each view. Install no script message handler, host object, or trust override.
Accept web URLs and `about:blank`. For a local file, grant WebKit read access only to that file.
Use WebKit's navigation and file policy for actions inside the page. A snapshot belongs to that WKWebView's viewport.

The host can claim Command shortcuts while its WebKit view has focus. Check the native menu first.
Send only key presses to the host. A declined shortcut follows normal AppKit dispatch.
Leave text input, physical Control bindings and standard editing shortcuts to WebKit.
Keep the key release with the recipient of the press where AppKit exposes it.

Forward only a GET with no body or body stream. The host receives a URL, so it cannot reproduce a form submission.
Reject other requests before notifying the host. A refusal must never turn a POST into a second request using GET.
Do not create a child WKWebView or load the request in the source view. A popup does not inherit local file access.
Disable automatic JavaScript windows because macOS permits them by default. A main-frame request identifies
the source context. Neither its navigation type nor a modifier flag proves user activation. A host that needs
user consent must obtain it itself.

Each navigation gets an ID. Observe URL and title changes separately because an in-page change can occur without a new navigation.
Report native errors to the caller. Serialize valid script results as JSON and encode a view snapshot as PNG.

WebKit's completion block keeps a view token, a request ID and a document generation. It does not keep a caller pointer.
On close, remove the token before stopping or releasing WebKit. Later callbacks cannot reach the caller or a replacement view.
If another navigation invalidates a request, complete it with the original ID and an error.
All ownership changes and callbacks run on the AppKit thread. The caller copies result bytes before the callback returns.

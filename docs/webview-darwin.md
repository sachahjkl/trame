# Embedded WebKit views on macOS

`trame:platform` can attach a WKWebView to a native Trame window on macOS.
Link WebKit and ImageIO in addition to the platform's AppKit and CoreFoundation frameworks.
Check `webview_available()` before offering the feature. Run all view calls on the AppKit thread.

| Call | Result |
|---|---|
| `webview_open(parent, callback, user)` | Attaches a hidden view. It delivers `Ready` before returning. Nil means the view did not open. |
| `webview_parent(view, parent)` | Moves the same view to a new window. Pass nil to detach it. |
| `webview_place(view, x, y, w, h, visible)` | Sets the frame from top-left client pixels. A hidden view retains the supplied size. |
| `webview_navigate(view, url)` | Submits an HTTP, HTTPS, `about:blank` or local file URL. |
| `webview_can(view, action)`, `webview_act(view, action)` | Checks or requests `Back`, `Forward`, `Reload`, `Stop` or `Focus`. |
| `webview_set_shortcut(view, callback)` | Sets the shortcut callback. Pass nil to remove it. |
| `webview_script(view, code, id)` | Submits JavaScript in this view's page. The reply contains JSON in UTF-8. |
| `webview_capture(view, id)` | Requests a PNG snapshot of this view's viewport. |
| `webview_close(view)` | Detaches the view, stops the load and consumes the handle. |

A true return from an asynchronous call means it submitted the request. The callback reports the result separately.
Keep the view handle until close. If its window is destroyed, attach the view to another live window or close it.

## Events

The callback receives a `Webview_Event` on the AppKit thread. Copy any bytes or strings that must survive the callback.
Keep callback work short. Queue updates for the next application step.

- `Source` and `Title` carry the URL and title as UTF-8 bytes.
- `Nav_Start` and `Loaded` carry the same navigation ID. Check `Loaded.ok` for success.
- `Script` and `Capture` carry the caller's request ID. A script without a value returns JSON `null`.
- `New_Window` carries a GET URL as UTF-8 bytes. If there is no URL, the data is empty.
  WebKit requests with other methods, a body or a body stream receive no new window and emit no event.
  The host decides whether to open it. WebKit creates no child view and keeps the source page.
  `source_main_frame` is true only when WebKit identifies the main frame of the sending view.
  An iframe or an unknown source gives false. This flag does not compare the source and destination origins.
  Trame disables automatic JavaScript windows. Neither `ok` nor `source_main_frame` proves user activation.
  If you require a user gesture, ask for confirmation in the originating view before opening the URL.
- If an operation fails, check `error`, `error_domain` and `error_code`. If WebKit gave no error, only `error` is set.
- A new navigation can invalidate an outstanding request. Its reply keeps the original ID and reports an error.
- `Failed` reports loss of the WebKit content process. Close the view or replace it. Closing or losing the view discards pending replies.

## Shortcuts

A `Webview_Shortcut` callback receives the `user` from `webview_open` and a platform `Key_Press` event.
The view must have keyboard focus. The native menu has the first chance to handle the shortcut.
Command sets `event.super` and adds `.Ctrl` to `event.mods`. The callback receives the repeat flag.
Return true to consume the press. Return false to let AppKit and WebKit handle it.
Queue any application changes for the next application step.

Ordinary typing, Option input and physical Control bindings stay with WebKit.
Command with arrows, Backspace or Delete also stays with WebKit.
The callback does not receive Command+A/C/V/X/Z, Command+Shift+Z, or Command+period.
Variants of Command+V also stay with WebKit.

## Isolation

Each view has its own nonpersistent WebKit data store. No host objects or script message handlers are installed.
Local navigation grants read access only to the requested file. WebKit applies the normal policy for loads and site isolation.
A snapshot uses only the WKWebView and its viewport. It can fail if WebKit cannot render that viewport.
JSON and PNG encoding run on a worker. Delivery returns to the AppKit thread.

## Tests

Run the `src/platform` tests with the `darwin_webview_` filter.
If `TRAME_DARWIN_DESKTOP_TEST` is enabled, run only in an isolated desktop session.
The desktop test uses `about:blank` and a static HTML string with no remote resources.

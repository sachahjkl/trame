# Rich clipboard (`platform.clipboard_*`)

Plain text stays `get_clipboard` / `set_clipboard`. The rest (`src/platform/clipboard.fm`; Windows in
`clipboard_win32.fm`, Linux in `clipboard_linux.fm` (Wayland and X11), other systems in `clipboard_stub.fm`: nothing there, nothing written):

macOS uses NSPasteboard for text, HTML, images and file URLs. See [the macOS protocol](macos-files.md).

```formula
// Copy a selection of a chat message: text and markup, one owner
platform.clipboard_set(app.win, {text = plain, html = markup, source_url = ""})

// Paste: what is there decides what the Paste item does
fmts := platform.clipboard_formats()
if .Image in fmts {
	if img, ok := platform.clipboard_get_image(app.win); ok {
		defer platform.clipboard_image_destroy(&img)
		attach_image(app, img.rgba, img.size)
	}
}
```

## Writing from a build

For HTML, images or a confirmed write, prepare the content on a worker with `platform.clipboard_write_prepare`.
Keep the input stable until preparation returns. Submit the result on the window thread with `platform.clipboard_write_submit`.
Pass the real window. Only a successful `.Clipboard_Data` reply with the same ID and `write = true` confirms publication.
If submission returns zero, destroy the prepared write on a worker. See [ownership and format rules](platform.md).

On Modus, the display driver does not confirm publication. Preparation returns nil and submission returns zero.
Destruction has no effect. Use `set_clipboard` for plain text without confirmation.

On Windows, the clipboard worker stages `CF_UNICODETEXT`, `HTML Format`, `PNG`, `CF_DIBV5` and `CF_DIB` as applicable.
On Linux, X11 and Wayland retain the offered bytes while another application reads them, even after a replacement.
One process worker frees replaced selections and offers. A reader or transfer can finish after the last window closes.
Opening a window starts the worker. Without a window, the first write starts it. If startup fails, the operation fails.
The worker sleeps without a timer. It wakes for queued work, the end of a pending grace period or the last release.
It stops after the last window closes and pending releases finish.
The current selection stays available to windowless readers.
Each local read retains one publication until the copy or image decode finishes. A new publication can complete during that read.
Separate reads can see different publications.

Use `clipboard_set_later(w, content)` on the window's thread. It copies the content before queuing it.
On Linux and macOS, `poll_events` publishes the content. On Windows, one worker per process publishes deferred text and
rich copies and serves widget pastes in submission order, even across windows.
The return value reports admission, not publication. A stopped or full queue refuses the request.

## Copy a large file selection

On a worker, resolve the selected paths. Build the optional text representation there.
Call `clipboard_prepare_files(paths, cut, text, source)` with absolute paths. The last three arguments are optional.
The result is a `Prepared_Clipboard` and a success flag. The batch owns the paths and text.

On the window thread, check the selection version. Call `clipboard_set_prepared(w, &batch)`.
True means the queue owns the batch. The call clears the caller's batch.
On macOS, an empty source uses the window source at queue admission.
If the call returns false, the caller still owns the batch.
Retry the submission or call `clipboard_prepared_destroy(&batch)` on a worker.
Destroy stale batches the same way. Never copy a live batch into two owners.

## Reading without waiting

Another program owns what it copied: a read asks it, and it may be slow or hung. `get_clipboard` and the
`clipboard_get_*` procedures wait for it (on Linux up to 0.5 s for the text, 2 to 3 s for the other flavours: the window
does not move meanwhile). `clipboard_request` delivers an answer in a later `poll_events`, as a `Clipboard_Data`
event. It queues the request on Linux and macOS; on Windows it reads in the call. For a Windows read from a frame, use the
widget paste API or `clipboard_read_later`.

```formula
// Ctrl+V: ask, and remember where the files go
app.paste = {id = platform.clipboard_request(app.win, .Files), dir = strings.clone(dir)}

// later, among the window's events
for e in events {
	if e.kind != .Clipboard_Data || e.clipboard.id != app.paste.id { continue }
	r := e.clipboard
	if r.ok { start_job(r.cut ? .Move : .Copy, r.files, app.paste.dir) }   // (job_add clones the paths)
}
```

| | |
|---|---|
| `clipboard_request(w, format) -> u64` | `.Text`, `.Files` or `.Image`; the request's id (never 0; 0: no window). `.Html` is answered not ok |
| `Event.clipboard: Clipboard_Reply` | `id`, `format`, `ok` (it was there), `text`, `files` (absolute paths), `cut` (a paste moves them), `data` and `mime` (an image as its owner holds it, still encoded: PNG, JPEG, BMP, or `image/x-dib` on Windows) |
| `clipboard_image_decode(mime, data) -> (Clipboard_Image, ok)` | the pixels of a reply's image; pure, for a thread of the program's: a large picture is not decoded on the interface's thread |

- One answer per request, in a later `poll_events`, never in the call. The text and the paths belong to the window: they
  live until the next `poll_events`. A program clones what it keeps.
- `ok` is false when the clipboard holds no such thing, or when its owner said nothing for 2 s (Linux): the read gives up.
- The process's store answers at once (for the next poll): an offscreen window, or the clipboard this process owns.
- Linux, another program's clipboard: the window's loop reads it. Wayland: `wl_data_offer.receive` into a pipe that
  does not block, watched by the loop's `poll` with the connection. X11: `ConvertSelection` into a property of the
  request's own, the answer (and an INCR transfer) taken with the connection's other events. A wait of the loop is
  shortened while a read runs, so that a silent owner is given up in time. The requests of a window run one after
  the other.
- Windows: the system keeps what was copied, the read is done in the call and its answer queued.
- `inject_event` of a `Clipboard_Data` (a test playing another program's clipboard): its strings are copied.

### Keep a file reply after the next poll

During a `Clipboard_Data` event, call `owned, ok := platform.clipboard_reply_take(w, event.clipboard)`.
Only a successful `.Files` reply from the current poll can transfer. The call moves the paths and the cut flag
without copying the files. A second call fails. After success, stop using all borrowed copies of the event.

Treat the paths and their order as read-only. A local paste can share their storage with the clipboard.
Pass `owned` to the worker. After processing or cancellation, call `platform.clipboard_reply_free(&owned)` there.
If the worker queue refuses the task, keep the reply until a worker can release it.
On Windows, `clipboard_read_later` already passes an owned reply to its callback.

### A widget's paste: text, files or an image (`ui.paste_request`)

A widget does not read the events itself: it asks with `ui.paste_request` and takes one answer with `ui.paste_answer`
(`src/ui/paste.fm`, the design in [src/md/features/paste.md](../src/md/features/paste.md)).

```formula
// a chat composer: its editor takes the text, the program the files and the image
res := ui.text_edit("###composer", &app.area, {wrap = true, paste = {.Text, .Files, .Image}})
if a, ok := ui.paste_answer(res.box.key, {.Files, .Image}); ok {
	switch a.kind {
	case .Files: for p in a.files { attach_path(app, p) }                     // (clone what you keep)
	case .Image: attach_bytes(app, a.image.data, a.image.mime)                // still encoded: PNG, JPEG, BMP, a DIB
	case .Text:
	}
}

// an image viewer: its pixels, decoded on the chores
if ui.key_press(.V, {.Ctrl}) { ui.paste_request(view_key, {.Image}, decode = true) }
if a, ok := ui.paste_answer(view_key); ok && a.image.rgba != nil { show(a.image.rgba, a.image.size) }
```

| | |
|---|---|
| `paste_request(key, kinds = {.Text}, decode = false) -> bool` | asks for one of `kinds` for the widget `key`; `decode`: an image comes with its pixels. False: no clipboard to ask |
| `paste_answer(key, kinds = PASTE_KINDS_ALL) -> (Paste_Answer, ok)` | the answer, in the build it is ready, when its kind is in `kinds`; once |
| `Paste_Answer` | `kind` (`.Text`, `.Files`, `.Image`; `.Nothing`: the clipboard held none of the kinds asked, so the program can say so, taken when `kinds` has it), `text`, `files` and `cut`, `image` (`data` and `mime` as the clipboard held them; `rgba` and `size` when decoded) |
| `Text_Edit_Options.paste`, `.paste_decode` | what the editor's Ctrl+V, Shift+Insert and menu ask for (`{}`: text) |
| `edit_menu(..., paste, paste_decode)`, `edit_paste(owner, kinds, decode)` | the same for a program's own menu of an editor |

- One kind wins, among those asked: files, then text, then an image. A file manager offers the paths as text too; a
  spreadsheet's cells come as text and as a picture.
- The kinds are asked one after the other. The next is asked only when the last came empty. Each Windows step uses
  the clipboard worker. Each Linux step uses `clipboard_request`.
- An image is decoded on the chores (`ui.task`) when the request said `decode`: its answer comes in a later build. A
  decode that fails still answers `.Image`, `rgba` nil.
- A text field takes `{.Text}` and only while it has the focus. An image-only clipboard pasted into it gives the field
  nothing; the program that asked for `.Image` on its key takes the image after the field, in the same build.
- One paste waits at a time: a second request replaces the first, its answers and its decode dropped. An answer nobody
  takes in its build is dropped. Its text, paths and bytes live until the next `paste_request`.

### The toolkit's fields

`ui.line_edit_copy`, `ui.text_edit_copy`, `ui.line_edit_cut` and `ui.text_edit_cut` return true when the field queues the command.
An empty selection queues nothing. Keep building the field with the same window and key. Use the editor procedures to change its buffer.
Direct writes to `buf` bypass revision tracking.

Each state captures up to 64 KiB per build and queues up to eight writes. A worker prepares the text.
For Cut, it also prepares the replacement buffer and undo snapshot. A successful write authorizes one deletion.
The field must still have focus, the same revision and selection, and permission to edit.
If the field disappears, the window closes or the write fails, Cut leaves the field intact.
Watch `Edit_Result.changed` in later builds. A paste waits for earlier writes, including writes that fail.

Set `Build_Params.window` to use the default writer. Other widgets can still use `clipboard_set = ui.window_clipboard_set`.
A custom `clipboard_set` alone cannot confirm a write. Supply `Build_Params.clipboard_write` for editor commands:

```formula
proc(w: ^platform.Window, write: ^platform.Clipboard_Write) -> u64
```

Follow `platform.clipboard_write_submit` ownership rules. Return zero to refuse and leave ownership with Trame.
Otherwise take ownership and return a unique request ID. Deliver one `.Clipboard_Data` event to that window with the same ID and `write = true`.
Set `ok = true` only after publication. If the application filters events, match its own window, ID and direction before removing a reply.

#### Order requests with other clipboard users

If a window shares a queue with another editor, set `Build_Params.clipboard_order` to a `ui.Clipboard_Order` callback.
Trame calls it on the owner thread with the window, a `ui.Clipboard_Phase` and a ticket. Keep each call nonblocking.

| Phase | Callback contract |
|---|---|
| `.Reserve` | At the gesture, accept ticket zero and return a new nonzero ticket. Return zero to refuse. |
| `.Ready` | Return the ticket when it reaches the head. Otherwise return zero. Wake the window when the head changes. |
| `.Release` | Remove the ticket even if the application has detached the window. Trame calls this once per reservation and ignores the result. |

The 30-second deadline starts at reservation. It uses monotonic time even when the UI clock stops.
If a manual loop skips builds, call `ui.clipboard_tick(s)` on the owner thread. Include its positive millisecond result in the next wait.
Zero means no deadline remains. On logical closure, call `ui.clipboard_cancel(s)` before reusing the state.
Cancellation prevents deletion. A native write already in progress can still change the clipboard.

`ui.line_edit` and `ui.text_edit` paste this way. Ctrl+V, Shift+Insert or a field menu's Paste asks with
`ui.paste_request(key, kinds)`; `begin_build` finds the answer among the events it is given, and the widget `key` inserts
its text in that build over its selection, in one undo step, if it is built and has the focus. A line edit asks for text
only.

- The ui takes the answers whose id it asked for and leaves the others to the program. A program that reads the events
  before the ui (its own requests) passes every `Clipboard_Data` event on to `begin_build`, and checks each id against its
  own requests.
- `Build_Params.window` is the clipboard asked. `Build_Params.clipboard_get` (a program's own clipboard in memory, a test
  without a window) is read at the request instead, and its text is given in the next build.
- A test's offscreen window reads the process's store. Wait for the paste result instead of counting frames.

## The procedures

| Procedure | |
|---|---|
| `clipboard_set(w, Clipboard_Content) -> bool` | every flavour given, one owner: `text`, `html` (a fragment) + `source_url`, `image`, `files` + `files_cut` |
| `clipboard_set_html`, `clipboard_set_image`, `clipboard_set_files` | shorthands |
| `clipboard_get_image(w) -> (Clipboard_Image, ok)` | straight RGBA8, top row first |
| `clipboard_get_html(w) -> (html, source_url, ok)` | the fragment between the offsets (or the comments), and the page it came from |
| `clipboard_get_files(w) -> ([]string, ok)` | absolute paths (copied in a file manager); waits for the owner: a paste uses `clipboard_request` |
| `clipboard_files_cut(w) -> bool` | true when the files on the clipboard were cut: a paste moves them |
| `clipboard_formats() -> Clipboard_Formats` | `{.Text, .Html, .Image, .Files}` that are there, without opening the clipboard |
| `clipboard_format_names(w)` | every format by name (diagnostics) |
| `clipboard_sequence() -> u32` | changes whenever a program (this one too) writes |
| `clipboard_watch(w, on)`, `clipboard_changed(w)` | the window wakes when the clipboard changes; `clipboard_changed` says so once (the first call says true) |
| `png_encode(img) -> []u8`, `png_decode(bytes) -> (Clipboard_Image, ok)` | PNG through the toolkit's codec ([png.md](png.md)), on every system; `png_encode` at `.Fast` |
| `clipboard_pick_mime(offered, wanted) -> string` | the first of `wanted` that `offered` holds, the case ignored; "" when none (pure) |
| `gnome_copied_files_encode(paths, cut) -> string` | the text of `x-special/gnome-copied-files` (pure) |
| `clipboard_files_cut_decode(mime, bytes) -> bool` | whether `x-special/gnome-copied-files` or `application/x-kde-cutselection` says cut (pure) |

## Cut files

A file manager's Cut and Copy put the same files on the clipboard. A flag tells the paste to move or to copy them:

```formula
// Cut: the program that pastes moves the files
platform.clipboard_set(app.win, {files = selected, files_cut = true})

// Paste: move or copy, as the program that put the files there asked
if paths, ok := platform.clipboard_get_files(app.win); ok {
	if platform.clipboard_files_cut(app.win) { move(paths) } else { copy(paths) }
}
```

`files_cut` without `files` writes no flag. Other programs see the flag as follows:

| System | Written | Read |
|---|---|---|
| Windows | `Preferred DropEffect` = `DROPEFFECT_MOVE` (2) for a cut, `DROPEFFECT_COPY` (1) else | the `DROPEFFECT_MOVE` bit of `Preferred DropEffect` |
| Linux | `x-special/gnome-copied-files` starts with `cut` or `copy`; `application/x-kde-cutselection` = `1`, offered for a cut only | the store's flag when this process owns the clipboard; else `application/x-kde-cutselection` = `1`, or `cut` as the first line of `x-special/gnome-copied-files` |
| other | nothing | false |

An offscreen window keeps the flag in the process's store, as it keeps the files.

## Windows formats

| Flavour | Written | Read, best first |
|---|---|---|
| text | `CF_UNICODETEXT`, CRLF line ends | (`get_clipboard`) |
| HTML | `HTML Format` (header with byte offsets, `SourceURL`) | `HTML Format` |
| image | `PNG` (alpha), `CF_DIBV5` (32 bits, alpha mask, straight alpha, sRGB), `CF_DIB` (opaque, over white, for programs that ignore alpha) | `PNG`, `image/png`, `CF_DIBV5`, `CF_DIB`, `CF_BITMAP` |
| files | `CF_HDROP` (UTF-16) + `Preferred DropEffect` = copy, or move for a cut | `CF_HDROP`; `Preferred DropEffect` for `clipboard_files_cut` |

The clipboard is shared: opening it is retried for a few milliseconds when another program holds it.

- `clipboard_read_later(w, format, answer, user)` queues a read with the deferred writes. On acceptance, the worker
  calls `answer(user, reply)` once. The receiver owns the reply and must call `clipboard_reply_free` when done.
  On refusal, the caller keeps `user` and the worker does not call `answer`.
- Opening a window prepares the worker, including for offscreen use without UI. `clipboard_worker_start()` also
  prepares it explicitly. Call it outside a frame callback.
- `ui.chores_stop` stops the worker within its shutdown bound. A program without UI can call
  `clipboard_worker_stop(bound)` to close admission and drain accepted requests. A zero bound waits for completion.

## Linux types (Wayland and X11)

| Flavour | Offered | Read from another program, best first |
|---|---|---|
| text | `text/plain;charset=utf-8`, `text/plain` (X11: `UTF8_STRING`, `STRING`, `TEXT`) | (`get_clipboard`) |
| HTML | `text/html` | `text/html` |
| image | `image/png` | `image/png`, `image/jpeg`, `image/bmp`, `image/x-bmp` (a screenshot tool or a browser's Copy image offers PNG; some tools offer JPEG only) |
| files | `text/uri-list` (CRLF line ends), `x-special/gnome-copied-files` (a `copy` or `cut` line, then one URI per line, no last line end), `application/x-kde-cutselection` (`1`, for a cut only) | `text/uri-list`, `x-special/gnome-copied-files` (GNOME Files: a `copy` or `cut` line, then the URIs) |

`clipboard_formats` says `.Image` and `.Files` for these types (a file manager's offer is `.Files` and `.Text`: KDE's
`text/uri-list`, `application/x-kde-cutselection` and the paths as text). `image/webp` is not read: `std:media/image` has no
WebP decoder. On Wayland the compositor tells a window what the clipboard holds when the window has the keyboard focus
(and just before it gets it again): an unfocused window reads what was there when it last had the focus.

## Pure conversions (every system)

- `dib_to_rgba`: a packed device-independent bitmap with a `BITMAPCOREHEADER`, `BITMAPINFOHEADER`, V4 or V5 header;
  1, 4 or 8 bits with a palette, 16 bits (5-5-5 or masks), 24, 32 bits (masks, an alpha mask or none); bottom-up or
  top-down. A 32-bit bitmap without an alpha mask whose fourth bytes are all zero is opaque; otherwise they are its
  alpha. Masks repeated after a V5 header (some writers do it) are skipped. Compressed bitmaps are refused.
- `rgba_to_dib(img, .Alpha_V5 | .Opaque_Over_White)`.
- `hdrop_encode`, `hdrop_decode` (UTF-16, or an old program's single-byte list).
- `html_format_wrap`, `html_format_fragment`, `html_format_source_url`.

Tests: `tests/clipboard` (conversions only: the user's clipboard is never touched by the tests; the Linux types above,
`clipboard_pick_mime`, a JPEG, a BMP and a PNG through `clipboard_image_decode`, the GNOME list and the cut flags).
`tests/scenarios` sets files, cut and copied, on an offscreen window and reads `clipboard_files_cut` back, and asks with
`clipboard_request`: no answer in the call, one per request at the next poll, none after. `tests/scenarios`
(`text_edit_test.fm`) pastes into a line edit and an editor (nothing in the build of Ctrl+V, the text after the answer,
one undo step) and drops an answer for a field that lost the focus; `tests/keyboard` pastes from a `clipboard_get`.
`tests/scenarios` (`paste_test.fm`) pastes files (cut), text over an image, an image-only clipboard into an editor
(nothing for it, the image for the program) and an image decoded on the chores; `tests/linux_desktop` reads another
program's `text/uri-list` as files.

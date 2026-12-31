# Drag and drop, fingers and pens (`platform`)

The API is the same on every system (`src/platform/dragdrop.fm`, `src/platform/pointer.fm`). Windows implements it
(`dragdrop_win32.fm`: OLE; `pointer_win32.fm`: `WM_POINTER`), Linux too (`dragdrop_linux.fm`: `wl_data_device`, XDND).
On macOS, AppKit exchanges local file URLs with Finder and other applications. See [the macOS protocol](macos-files.md).
Other systems build with `dragdrop_stub.fm`, which answers "not supported" (`drop_target_enable` returns false,
`drag_start` returns `ok = false`). `Pointer_*` events come on Windows (fingers and pens) and on Wayland (the pens of
a tablet, `tablet_wl_linux.fm`; on X11, XInput 2 via `libxcb-xinput.so.0`, `x11_pen_linux.fm`).

## Receiving drops

```formula
platform.drop_target_enable(win, true)        // false: refused (no OLE on this thread, an elevated process)
for e in platform.poll_events(win, false) {
	#partial switch e.kind {
	case .Drop_Enter, .Drop_Over:
		d := platform.drop_data(win, e.drop_offer)
		platform.drop_set_effect(win, accepts(d, e.pos) ? platform.drop_effect_for(e.drop_allowed, e.mods) : nil, e.drop_offer)
	case .Drop:
		batch := platform.drop_data_take(win, e.drop_offer)
		handle(batch.data, e.pos)
		platform.drop_batch_destroy(&batch)
	case .Drop_Leave:
		platform.drop_data_release(win, e.drop_offer)
	}
}
```

- `Event.drop_offer` is local to the destination window. Every event for the offer and its `Drag_Data.offer` carry
  the same identifier. Use it to distinguish drops from the same poll.
- `drop_data(win, offer)` borrows data. Read it before the next dispatch, poll, release or transfer.
  Without `offer`, the call selects the active or latest offer. `drop_active` and `drop_has_files` also accept the identifier.
- `drop_data_take(win, offer)` moves a completed drop in constant time with respect to the payload size.
  A successful batch has `batch.data.offer != 0`. An active, unknown or consumed offer returns an empty batch.
  To move a `Drop_Leave` batch for disposal, pass `include_leave = true`.
- Give the batch to one owner. That owner calls `drop_batch_destroy(&batch)`, which frees the data with its original
  allocator and clears the batch. The allocator must remain valid until the batch is destroyed.
  If a worker takes the batch, the allocator must support concurrent use and free operations from that worker.
  On Linux and Windows, Trame uses `context.allocator` from the first initialization of drag and drop on the window.
  Use a thread-safe allocator at initialization if a worker will own batches. On macOS, Trame uses the system heap.
- Received file paths are views into one byte allocation. The offer owns the byte allocation and the array of views.
  Releasing an offer or destroying a batch frees at most two file allocations, regardless of the path count.
  If a worker rejects the batch, the caller still owns it and can destroy it immediately.
  Do not free or modify individual paths in received data.
- `drop_data_release(win, offer)` frees unclaimed terminal data on the calling thread. The window retires unclaimed
  data from older offers when it retires their events, and releases the latest data at the next entry or on close.
- Events come at the pointer's position (client pixels), with the modifiers held and `drop_allowed` (what the source
  allows). Windows reads the data on entry and checks for late formats at the drop. It retains paths already received. On
  Linux (X11 and Wayland) only at the drop, the source serving each type over a pipe or a selection: before it,
  `drop_types(win)` says the MIME types the drag offers (a program's own, `text/uri-list`...), which a target judges a
  drop by.
- On macOS, the offer data holds the paths from `Drop_Enter` onward. AppKit uses a provisional effect until the
  app calls `drop_set_effect`. If the app refuses the drop, it gets `Drop_Leave`.
- On macOS, call `drop_target_effects(win, effects)` after `drop_target_enable` to restrict the effects the window accepts.
  AppKit uses the intersection of this set and the source's offers, which appear in `Event.drop_allowed`.
  The default accepts every offered effect. Pass an empty set to refuse drops.
- The system asks synchronously what a drop would do; the app answers in its next frame with `drop_set_effect`. The
  window gives the system the app's last answer (nil = refused). This is what browsers do with their renderer.
  When you pass the offer identifier, the call applies only while that offer is active.
  On Wayland, a changed answer goes to the active offer immediately, even if the pointer stops after entering the window.
  `Drop_Enter`, `Drop_Over` and `Drop` carry the latest keyboard modifiers available to the Wayland client.
  If the source receives Escape before the drop, it cancels the drag.
  Set `Drag_Carry.cancelled` to a pointer to a Boolean to detect this explicit cancellation on Wayland.
  A compositor that sends only `cancelled` gives no way to distinguish Escape from a drop on empty space.
- On Windows and Wayland, a drop released where the app's last answer was nil comes as `Drop_Leave`, not `Drop`. On
  Wayland the app's answer after `Drop` (a `drop_sync_set` callback can still refuse) decides whether the source hears
  that the drop was taken.
- `drop_effect_for(allowed, mods, preferred)`: the usual convention (Ctrl copies, Shift moves, Ctrl+Shift or Alt
  links).
- Formats on Windows: `CF_HDROP`, `CF_UNICODETEXT`, `HTML Format` (the fragment is returned without its header:
  `html_format_fragment`), `UniformResourceLocatorW` / `UniformResourceLocator`, `PNG`, and a private format for the
  app's own MIME types (`Drag_Data.custom`, `drag_custom_encode`).

## Starting a drag

```formula
d: platform.Drag_Data
d.url, d.text = "https://example.com/", "Example"
effect, ok := platform.drag_start(win, d, {.Copy, .Link}, platform.Drag_Image{rgba, {w, h}, {w / 2, h / 2}})
```

`drag_start` blocks while the user drags (the system's loop runs) and returns the effect the target chose, nil when
the drag was given up. Call it between frames, from the press-and-move that started the drag; an app that wants
in-window drags without the system's loop handles those itself and calls `drag_start` when the pointer leaves the
window. `drag_threshold(win)` is the distance the system uses before a press becomes a drag.

On macOS, supply absolute paths in `Drag_Data.files` and start the drag while the left button is still held.
AppKit shows a document icon. Outgoing drags can carry multiple files, UTF-8 text, HTML, a URL with a title, and PNG bytes.
Custom MIME entries use the private pasteboard type `software.froment.trame.drag-entries` and the shared drag codec.
Give AppKit prepared data. The drag does not read files, write temporary files or change the general clipboard.

### Large file selections

Prepare the paths on a worker with `batch, ok := platform.drag_prepare_files(paths)`.
The `Prepared_Drag` owns the paths in `batch.data.files`. Keep the batch alive across nested frames.
Before starting the drag, check the window, the selection version and the original pointer gesture.
On the window thread, call `platform.drag_start_prepared(win, &batch, allowed, image, carry)` once.
The last two arguments are optional. The result has the same meaning as `drag_start`.
After the call returns, release the batch on a worker with `platform.drag_prepared_destroy(&batch)`.
Also release unused batches when the gesture ends early or the selection changes.

### A box dragged out (`ui.Drag_Out`)

A cell, a card or a row whose file (or text) goes to another program by a drag: the press past the threshold, one drag
a press, and a record instead of the system's drag in a window that cannot drag (offscreen: a test).

```formula
app.drag: ui.Drag_Out                                   // zero is ready; ui.drag_out_destroy(&app.drag) at the end
sig := ui.signal(cell)
ui.drag_out_files(&app.drag, cell, sig, {path})          // in each box that can be dragged out
```

| Call | What it does |
|---|---|
| `drag_out(d, b, sig, data, allowed)` | Queue a drag once per press after the pointer crosses the threshold. Returns the previous drop effect for this box and whether this build queued a drag. |
| `drag_out_run(s)` | Custom hosts call this after drawing. Trame hosts and test sessions do this automatically. |
| `drag_out_files(d, b, sig, files, allowed)` | `drag_out` with files; the data is made only when the drag starts |
| `drag_out_start(d, data, allowed, carry, image)` | start the system drag now, with an optional frame callback and preview |
| `drag_past_threshold(sig)` | the left button, pressed on the box, moved past `drag_threshold` since its press |
| `Drag_Out.recorded`, `drags` | in an offscreen window: the files (else the text) each drag would have taken, and their count |
| `drag_out_destroy(d)` | frees what was recorded |

The file tree drags its rows out with it (`File_Tree.drag_out`).

Call `dragdrop_thread_init()` first thing on each interface thread (Windows: OLE needs a single-threaded apartment,
which a decoder library joining the multithreaded one first would make impossible). OLE is initialized once per thread:
`drop_target_enable` and `drag_start` ask the same, and a thread in the multithreaded apartment does not stop another.

### Permission settings

On a worker, call `platform.application_bundle_path(allocator)`. Free the returned string with the same allocator.
On macOS this checks the main application bundle, including the executable location. A bare executable returns `""`.
`platform.permission_settings_url(permission)` selects the Screen & System Audio Recording or Accessibility pane.
Other systems return `""` for both paths. If the URL is empty, omit the controls.

In a column, give the controls the available width. Use `ui.set_logo` once for the window.

```fm
if ui.permission_help(.Screen_Recording, app.bundle) {
    ui.open_permission_settings(.Screen_Recording)
}
```

The button responds to clicks, keyboard activation and accessibility actions. `ui.open_permission_settings` queues
the URL on the launch worker. Apple can change these settings URLs. Check access again on the next explicit request.
When the logo and path are available, the logo offers the bundle as a file for copy. System Settings can refuse
a drop. Use the + button to add the application to the list.

### The drag image

`Drag_Image{rgba, size, offset}` takes straight RGBA. Give both the size and the hot spot in physical pixels
of the source window. Measure the hot spot from the top left. It can lie outside the picture.
`drag_image_fade(img, 0.7)` makes the usual translucent ghost, `drag_image_fit(img, {480, 480})` a copy that fits.
After `drag_start`, `drag_image_held(win)` reports the fitted size and hot spot in physical pixels.
Wayland converts both to surface units at the source window's scale. A viewport keeps the full buffer resolution.
Without a viewport, Trame resizes the buffer to the surface dimensions.

### A file preview

When the press crosses the drag threshold, keep the preview inputs. After the build, call
`ui.file_drag_image(state, title, icon, count, tint, thumbnail, allocator)`.
Use the pressed file's name and a Lucide glyph.
`count` is the total number of selected items. A cached RGBA thumbnail can replace the glyph.
The preview uses the active theme and keeps the extension visible when it shortens a long name.

Pass the result as `image` to `platform.drag_start` or `ui.drag_out_start`. If the drag draws more frames,
use a heap allocator. Free `image.rgba` with that allocator after the call returns.
`ui.file_tree` supplies the preview automatically.

### A window that follows the drag (tearing off a tab)

On Windows and X11 a program moves a torn-off window itself (`move_window`, from the pointer's screen position). On
Wayland a client can neither move a window nor know the pointer's screen position: `drag_start(..., carry =
Drag_Carry{window = window, grab = grab, frame = frame, user = user})` asks the compositor to move `window` with the pointer, held at `grab` (window
pixels from its top left, scaled to logical surface units), while the drag runs (`xdg-toplevel-drag-v1`).
`drag_carry_supported(win)` says whether the compositor offers it. Without it, the program makes
the window at the drop instead. Both a newly detached window and the source window itself (`carry.window == win`, for a
single-tab window) can be carried.

On Wayland, set `carry.preview_drawn` to a pointer to a Boolean that lives through `drag_start`.
Set it to true when your target draws a replacement preview. Clear it on leave to restore the floating image.

```formula
if platform.drag_carry_supported(src.win) {
	torn := open_window_for(tab)   // one of this thread's windows, opened before the drag (hidden or shown)
	effect, ok := platform.drag_start(src.win, data, {.Move}, carry = {window = torn.win, grab = {60, 16}, frame = draw_all, user = app})
}
```

The carried window never receives the drag's `Drop_*` events (the compositor leaves it out of the target's choice). A
drag that ends cancelled: the program closes the window it made, as the protocol asks. `frame` is called right after the
drag starts on Wayland, then from the drag loop on Wayland and X11. Both call it with no `window` too.

A tab dragged out of a tab bar has its whole machine in `ui.Tab_Out` ([tab-drag-out.md](tab-drag-out.md)): it
chooses the window, the carried window or the icon, and calls `drag_start` itself.

### The app's own drag coming back

`drag_start` blocks the app's normal frame loop. `drop_sync_set(win, handler, user)` makes the window ask `handler` at once for
each `Drop_*` (it returns the effect, and handles the `Drop` inside the call), so the drop is handled before
`drag_start` returns. This holds for every window of the thread while one of its drags runs, not only the source: a
drag over another window of the program is answered at once too.

On Windows, set `carry.local_drop_frame` to draw after synchronous local enter, move, leave, and drop events.
It receives `carry.user` and runs only between frames. The drag-loop callback `carry.frame` is for Wayland and X11.
If the target already refreshes the preview in its handler, leave `local_drop_frame` unset.
Keep the source, local targets, and callback data alive until `drag_start` returns.
Do not start another system drag from a frame callback.

Use `handler, user := platform.drop_sync_get(win)` before replacing a drop handler temporarily.
After the drag, restore both with `platform.drop_sync_set(win, handler, user)`.

## Tests and remote control

- `drag_script(win, steps)`: the next `drag_start` follows `steps` (client points; outside the client area = over
  another application; the last one is the release) through the window's own drop target, never the real mouse.

- `drop_inject(win, kind, pos, &data)`: the same events with data of the app's choice, through `inject_event`.
  For an offscreen window, first call `drop_target_enable(win, true)`. Disabling the target queues a leave for an active offer and refuses new injections.
- Every event made by `inject_event` has `Event.injected` set: an app that reads the pointer's screen position from the
  system during a drag of its own (a window carried across the screen) takes the event's position for these instead.
- `drop_self_test(win, data, pos, allowed)` (Windows): the data object `drag_start` would build goes through the window's
  own drop target, so both conversions and the events are tested without a mouse (`tests/dragdrop`).

## Fingers and pens

`Pointer_Down`, `Pointer_Move`, `Pointer_Up`, `Pointer_Cancel` carry `Event.pointer` (`Pointer_Info`: `id`, `kind`
touch or pen, `primary`, `pressure` 0..1, `measured`, pen `tilt` / `twist` (turns) / `barrel` / `eraser`, touch `contact` size).
`pressure` follows Pointer Events: 0 out of contact, 0.5 in contact for a device that measures none; `measured` says the
device gave it. The mouse keeps `Mouse_*`, which now also carry `buttons` (the buttons held after the event). The
emulation of the mouse for a finger or a pen still arrives, marked `emulated`: an app that only knows the mouse works
unchanged, one that follows pointers skips those (`Event.pointer.kind` says whether a finger or a pen is emulated).
Windows emulates the mouse itself; on Wayland a client that takes the tablet gets no mouse events for the pen, so the
backend makes them (the tip is the left button, its press on the title bar moves the window). `pointer_buttons` and
`pointer_pressure` give the Pointer Events values; `pressure_of(raw, full)` scales a device's raw pressure to 0..1.

On Wayland the pen shows the window's cursor through `wp_cursor_shape_v1` (without it, the compositor's own); a
custom cursor's picture shows as its fallback shape. The pads of a tablet (their buttons, rings and strips) are not read.

In `trame:ui`, `ui.pointer_device()` is the `Pointer_Info` of the device that moved the pointer last in this build (a
mouse: `kind` `.Mouse`, id 1), and `ui.pointer_pressure()` its pressure as `trame:ink` takes it: the measured pressure
while the tip or the finger is down, else 0. Several moves in one frame: the last one's.

```formula
if drawing { append(&stroke, ink.Sample{at = ui.mouse_pos(), time = now_ms, pressure = ui.pointer_pressure()}) }
```

A test draws with a pen through its session: `session.pen_press(s, at, pressure)`, `pen_move`, `pen_hover`,
`pen_release`, and `pen_drag(s, from, to, {0.2, 0.9})` (the pressure goes from the first to the second along the
stroke). Each gives the pen's `Pointer_*` event and its emulated mouse event, as Windows does.

`input_devices()` (mouse, pen, touch points), `touch_max_points()`, `primary_pointer` / `any_pointer`: what the
computer has, as the CSS media features `pointer` / `any-pointer` / `hover` / `any-hover` describe it.

### Gestures

`Touch_Gesture` (pure: give it positions and times): `touch_gesture_down / move / up / cancel` and, every frame while a
finger is down, `touch_gesture_tick` return `Tap`, `Pan` (`pan`: how far the content follows), `Pinch` (`scale` about
`pos`, plus `pan`), `Long_Press`, `Fling` (`velocity`, px/s) or `End`. `touch_fling(velocity, friction)` gives where
a fling glides to and for how long (until its speed falls under `input_defaults().fling_stop_speed`, [feel.md](feel.md)).

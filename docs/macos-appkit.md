# AppKit windows

Open native windows from the main thread. Each poll runs the application event queue.
Call `platform.show_window` after the renderer is ready. `platform.open_window` leaves the window hidden.
To detach a tab, call `platform.show_without_activation(w)` on the new hidden normal window.
The source keeps keyboard focus. A click or `platform.raise_window(w)` can activate the new window later.
An integrated title bar follows the macOS double-click setting. Fill uses the visible screen area and restores the previous frame on a second double-click.

On the AppKit thread, `platform.ordered_windows(nil)` counts visible normal Trame windows, including covered windows.
Pass a `[]^platform.Window` to get the number written in front-to-back order. Panels and minimized windows are excluded.
A zero-length slice of an existing buffer writes no entries and returns zero.
Use the returned count. Window order can change between calls.

On Darwin, `Event.screen_point` is a `Maybe([2]f64)` for native mouse presses, moves and releases.
It records global points at callback time. The origin is the upper left of the primary screen. Y increases downwards.
Use it for tab drags across windows. `Event.pos` remains in client pixels.
Injected events and releases caused by lost capture have no screen point.
Read the returned events for the window passed to `platform.poll_events`.

For Finder requests, set `Host.open_batch` to receive one owned `platform.Open_Batch` per frame.
Pass the batch to a worker. Call `platform.open_batch_destroy(&batch)` once, even if the worker refuses it.
The batch remains valid after the window closes. `Host.open_documents` borrows paths only during the callback.
If both callbacks are set, `open_batch` takes priority. Host registers the window before it polls or waits.
Clear both callbacks to release the window's eligibility. Any unclaimed batch stays in the queue.

Trame delivers an assigned request before it checks whether the window is minimized. Call `platform.raise_window`
to restore it. A native panel or a window without a handler cannot receive Finder batches.
If another batch remains, Trame wakes its assigned owner.
To close from the callback, request closure and let the event loop finish the frame before `host_close`.

Use `platform.native_surface_handles` to get the window's Metal surface. The `surface` field
borrows the window's `CAMetalLayer`. Destroy the renderer surface before destroying the window.
The drawable size and input positions use backing pixels. Window positions use AppKit desktop
points with the vertical axis pointing down.

The application menu provides native application, editing and window commands.
On key presses and releases, `Event.super` reports Command and `Event.physical_ctrl` reports physical Control.
Use these fields for web keyboard events. Either modifier sets the shared `.Ctrl` flag.

For a window managed by `host.Host`, assign `menu_command: proc(h: ^host.Host, token: string) -> bool`.
Install the callback separately on each window that owns commands. Remove manual reads from its input and build hooks.
Recheck the command against the current selection, focus and permissions. Return true to continue, even when ignoring a disabled command.
If the window accepts a close or stops handling input, return false. Host skips the remaining events, commands, builds and presentation.
`after_frame` still runs. Defer window destruction until the frame returns. If the window refuses a close, return true to continue.
Host cancels pending editor transfers on retirement. In a manual loop, call `ui.clipboard_cancel(s)` at the same boundary.
The platform releases unread event payloads on the next poll or at window destruction. Reopening starts with fresh input.
The token lasts only for the callback.

Host splits the original events before filtering. Each nonempty prefix finishes `input`, `builds` and `after_build` before the next command.
Equal positions run in queue order outside the build. Host builds the final state even when the last command follows all events.
Only the first build advances time. Host skips `still` for command batches and draws at most once.
A minimized window handles its own commands without presenting. Nested polls on the same window return no events during delivery.
Host blocks nested frames on the shared renderer. New commands wait for the next poll.

For a manual loop, leave `menu_command` nil. Call `platform.next_menu_index(w)` after `platform.poll_events`.
The index gives the number of events to process before the next menu command. Zero means before the first event.
At that index, call `platform.take_menu_command(w, allocator)` and read the index again. Stop if the command is empty.
Process all commands at the same index, including `len(events)`. A result of `-1` ends the commands for this poll.
Commands queued after the poll wait for the next poll. Unconsumed commands precede the next slice of new events.
With `TRAME_DARWIN_DESKTOP_TEST=true`, call `platform.inject_menu_command(w, token, event_index)` between polls.
It copies the token without installing a menu. Queue at least `event_index` events for the next poll.
Zero places the command before the first event. Equal indices keep injection order. Check the Boolean result before polling.
Use `platform.events_waiting(w) || platform.next_menu_index(w) >= 0` to include unconsumed commands.
`platform.discard_menu_commands(w)` frees all unread commands, including those queued since the poll.
It preserves the menu model, returned event slice and strings already taken by the caller.
When `platform.request_close(w)` returns true, stop routing commands to the window. The next poll processes the close request.
Command invokes Trame's Ctrl bindings. AppKit sends committed text separately from key presses.
Use `platform.ime_preedit` and `platform.ime_set_cursor_rect` to draw preedit and position the
input method's candidate window. Trame does not send the editor's surrounding document to AppKit.

Use `platform.wake_handle` and `platform.wake_signal` to wake the event pump from a worker.
Stop the worker before destroying the window. Close and Quit request closure through each window's
event queue. Use `platform.cancel_close` to keep a window open.
You can open [new file panels](dialogs.md) for the window after cancelling close.

Call `platform.raise_window` to bring a specific window to the front, for example after a second
instance forwards a launch request. AppKit restores the target first if it is minimized.

CPU pixel presentation, custom cursor images, arbitrary overlay input regions and vblank timing
are unavailable on AppKit.

## Tests

Build and run the platform tests on macOS:

```sh
formula build --test --collection trame=src --collection vendor=vendor src/platform -o build/platform-tests
./build/platform-tests
```

On an isolated macOS desktop, add `-D TRAME_DARWIN_DESKTOP_TEST=true` to the build. Run the native
window test with `FORMULA_TEST_FILTER=darwin_desktop_surface_wake_and_close`.
The test opens two windows. It checks drawable size after resize, wake routing and close cancellation.
`darwin_desktop_raise_restores_minimized_window` checks that an explicit raise restores the target and makes it key.
`darwin_desktop_file_panel_after_cancel_close` checks that a new sheet opens and the previous owner identity stays invalid.

Use `examples/hello` for the renderer and text input test. Move the window between displays with
different scales. Type in the editor with a dead key and with an input method that shows candidates.
Check editing commands from the menu and the keyboard.

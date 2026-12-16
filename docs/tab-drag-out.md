# A tab dragged out of its bar (`ui.Tab_Out`)

One machine for every program that has tabs: the person drags a tab along its bar, onto another window's bar, or out to
a window of its own, and sees on every system what follows the pointer and where the tab lands. The design is in
[src/md/features/tab-drag-out.md](../src/md/features/tab-drag-out.md).

## Setting up

For transfers inside one process, set `ended` and move the live tab there. With no payload,
Trame offers a private marker. With no window factory, Wayland uses the drag icon.
Trame restores the previous drop handler after the drag.

For a custom strip, call `ui.tab_gap_shift(index, source, gap, extent)` with indices from the original layout.
Use `-1` for a source or destination outside this strip. Animate the result with `ui.anim`.
Pass the offset to `ui.strip_nudge`. Test the pointer against the original tab positions.

On Wayland, `ui.tab_out_marker` replaces the floating image with the insertion preview.
If you draw the preview yourself, set `m.preview_drawn = true` when you draw it.
Trame clears the flag when the insertion position changes or the drag ends.

If you omit `program.open`, the desktop carries an image until release. Create the window on `New_Window`.

For a compact icon, set `Tab_Out_Program.card(user, tab)` to build the icon and title in a horizontal row.
Optionally return a `Tab_Surface` from `card_surface(user, tab)` to choose the background.
Call `ui.tab_out_card(m, win)` once after all bars in each window's build.
The source draws a 10 × 2.2 em card that fits the client. An insertion marker takes priority.
Trame requests the capture without blocking. Without a callback it captures the original tab.
Trame spends at most one readback attempt per source build. If the source stops drawing, a 100 ms deadline
lets the drag start with a plain accent plate.

To inspect the exact image used by the native drag, call `ui.tab_out_drag_image(m, allocator)`.
Free the returned pixels with that allocator. The hot spot includes the shadow margin.

For a cropped tab without margins, call `ui.tab_preview_image(picture, grab)` with the press relative to the tab.
Free the returned image's pixels after the drag. The original capture stays yours.

For a compact system drag image, capture the opaque title card with a margin on all sides.
Call `ui.tab_preview_mask(image, margin, radius)` with physical pixel sizes. This replaces the margin and
rounded corners with a soft black shadow. Add the margin to both coordinates of the original press.
If the card is smaller than the tab, scale the press coordinates to the card before adding the margin.

One `ui.Tab_Out` for the program (all its windows):

```formula
app.tab_out = ui.Tab_Out{
	program = {
		payload = tab_payload,   // fills a system drag's data: the program's own MIME type and the tab's id
		open    = tab_window,    // makes a window holding the tab alone (or the source window, for its only tab), and the grab
		frame   = draw_windows,  // draws the program's windows while a system drag holds the thread
		ended   = tab_ended,     // acts on the end: Moved, New_Window, Taken, Cancelled
		user    = app,
	},
	renderer = &app.renderer,    // capture the tab alone (nil: a plate of the tab's size)
}
```

## In each build of a bar

```formula
for t, i in tabs {
	b := build_tab(t, i)
	b.fixed_pos.x += ui.tab_out_shift(&app.tab_out, win, BAR, i)   // the room for the marker
	if ui.tab_out_signal(&app.tab_out, win, BAR, i, t.id, ui.signal(b)) { /* the carried tab: dim it */ }
}
ui.tab_out_marker(&app.tab_out, win, BAR)                          // a faint tab with the accent's border at the gap
ui.tab_out_bar(&app.tab_out, win, BAR, bar.rect, edges, vertical)  // edges: n + 1 values, client pixels
```

- `edges` are the tabs' leading edges and the last one's trailing edge, as laid out without the drag.
- `tab_out_bar` of the source window also reads the pointer, the button and Escape, once a build.
- `announce` holds a sentence for a screen reader after each change: give it to the window's live region.

## Between frames

```formula
ui.tab_out_run(&app.tab_out)            // starts the transport of a tab that left its bar (a system drag blocks here)
ui.tab_out_window_gone(&app.tab_out, w) // a window closes: its bars go, a drag it held ends
```

On Windows, Trame passes `program.frame` as `Drag_Carry.local_drop_frame`.
It runs after each synchronous enter, move, leave or drop on a local target.
The frame draws the current insertion marker while the Shell keeps the drag image under the pointer.
Keep the source and local target windows alive until `tab_out_run` returns.
Do not start a system drag from `program.frame`.

## The ends

| End | The program |
|---|---|
| `Moved{to}` | moves the tab to `to.gap` of bar `to.bar` of `to.window` (the gap counts the tab in its own bar); closes `window` when it was made for the tab |
| `New_Window{window, at}` | keeps `window`, or opens one (`at`: where, when the system gives positions) |
| `Taken` | another program took the tab (a move): closes it here |
| `Cancelled` | closes `window` when it was made for the tab; the tab stays where it was |

`tab_out_command()` is the text of the command "Move tab to new window": list it in the palette and the tab's menu.
`ui.tab_out_icon` makes the drag icon from a window's picture (it is public for a program that runs its own drag).

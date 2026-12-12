# Log view

Use `ui.Log_View` for a bounded, ordered stream of single-line records.
The [stream example](../examples/stream/main.fm) filters simulated server-sent events on its worker.
The [docking console](../examples/docking/build_output.fm) reads a build log on a worker.
Pass the path as the first argument to `docking`. The default is `build/test_logs/tree.log`.

## Publish a batch

1. Give each `ui.Log_Record` a positive, strictly increasing `sequence`. Keep that identity across batches.
   Supply the timestamp, severity and source as display strings. Include the severity in words.
2. On the worker, call `ui.log_snapshot(records, capacity, revision, filter)` with the complete current batch.
   Use positive capacity and increasing positive revisions, including across filter changes.
   The worker keeps the newest `capacity` input rows, then matches `filter.contains` literally against the message.
   The snapshot owns copies of all matching strings.
   For newest first, pass `order = .Descending`. Keep the input chronological in both modes.
   The worker builds the position map and the copy text in display order.
3. When the query changes, increment `view.filter.generation`. Give the worker a stable copy of that filter.
4. Post the snapshot to the interface. In the callback, call `ui.log_publish(&view, &snapshot)`.
   This consumes the snapshot. It returns false for a stale revision or a different generation.
   If delivery fails, call `ui.log_snapshot_destroy(&snapshot)` on the undelivered snapshot.

## Draw and handle actions

```fm
ui.next({width = ui.fill(), height = ui.fill()})
action := ui.log_view("###events", &view)
if action.kind == .Copy { ui.window_clipboard_set(action.text) }
```

The list is one Tab stop. Use the arrows, Page Up, Page Down or Home to read.
Hold Shift to extend the selection. Ctrl+A selects all filtered records.
The list keeps the visible sequence and clips the selection to surviving records.
Press End or scroll back to the bottom to follow new records.
For a stream that grows at the top, set `view.follow = .Head` before drawing.
Home and scrolling back to the top then resume following. Order and follow edge are independent.

Pass `ui.Log_Options{draw_row = draw, user = state, row_height = height}` as the third argument.
The view calls `draw(record: ui.Log_Record, user: rawptr)` only for rows that intersect the viewport.
Build cells directly there. The list owns focus, selection and pointer input.
Use a fixed height in pixels or zero for the default. The message supplies the accessible name and clipboard text.

| Gesture | `Log_Action.kind` | Data |
| --- | --- | --- |
| Ctrl+C | `.Copy` | Inclusive `first` and `last` sequences, filtered `rows` and newline-separated message `text` |
| Enter or double-click | `.Reveal` | Active sequence in `first` and its `source` |
| Ctrl+Home (Ctrl+End in descending order) | `.Request_Older` | Oldest available sequence in `first` |
| Right-click | `.Context_Menu` | Clicked sequence in `first`, independent of the selection range |
| No action | `.None` | None |

Use action strings and rows before the next accepted publication. Copy them for asynchronous use.
Call `ui.log_view_destroy(&view)` after the last callback.

The [headless test](../tests/log_view/log_view_test.fm) checks keyboard actions, wheel scrolling, stale results and contrast.
It appends 10,000 rows and then evicts the first selected row.

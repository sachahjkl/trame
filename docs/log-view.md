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

| Gesture | `Log_Action.kind` | Data |
| --- | --- | --- |
| Ctrl+C | `.Copy` | Inclusive `first` and `last` sequences, filtered `rows` and newline-separated message `text` |
| Enter or double-click | `.Reveal` | Active sequence in `first` and its `source` |
| Ctrl+Home | `.Request_Older` | First available sequence in `first` |
| No action | `.None` | None |

Use action strings and rows before the next accepted publication. Copy them for asynchronous use.
Call `ui.log_view_destroy(&view)` after the last callback.

The [headless test](../tests/log_view/log_view_test.fm) checks keyboard actions, wheel scrolling, stale results and contrast.
It appends 10,000 rows and then evicts the first selected row.

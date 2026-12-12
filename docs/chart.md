# Inspect a time series

Use `ui.chart` for evenly spaced samples when the user needs exact readings. For a small, read-only history, use `ui.line_graph`.

1. On a worker, fill a slice of `ui.Chart_Sample` in time order. Keep a slot for each missing sample.
2. Give `ui.chart_prepare(samples, columns)` a writable slice of `ui.Chart_Column`. Allocate one column per desired display interval.
3. Publish the resulting `ui.Chart` with both slices. Keep them immutable and alive through the draw.
4. Set the size with `ui.next`. Pass a stable cursor and a formatting procedure to `ui.chart`.

```formula
ui.next({width = ui.fill(), height = ui.px(120)})
reading := ui.chart("Frame duration###frames", trace, &frame, frame_text)
if reading.index >= 0 { ui.label(frame_text(reading)) }
```

The text before `###` names the slider. The formatter supplies its accessible value.
The returned `ui.Chart_Reading` contains the original zero-based index and sample.
An empty series returns index −1 and takes no focus. With no column storage, only the cursor is available.

Press Tab to focus a chart. Use Left and Right for adjacent samples. Use Home and End for the endpoints.
Click or drag to select the nearest sample. A square marks the reading. A short dash replaces it for missing data.
The strip below the plot marks intervals with missing or non-finite values. These intervals show isolated points.

The [example](../examples/chart/panels/panels.fm) prepares session token counts and a frame trace with `ui.task`.
It keeps 4,096 frame readings in 256 display columns. A spike and a recording pause remain visible.
Run `./build/run_tests status` for the million-sample case. Run `./build/run_tests node_graph` for the offscreen keyboard test.

# Timeline

Use `ui.timeline` to select a clip or inspect a trace interval. For overlapping intervals, use a separate lane per track or worker.

```formula
selected: ui.Timeline_Selection
clips := []ui.Timeline_Item{{1, 0, 60, "Title"}, {2, 60, 180, "Interview"}}
cut := ui.timeline("###video", "Video", clips, 20, 180, selected)
if cut.id != 0 {
    selected, playhead = cut, cut.start
}
```

Pass a stable widget ID, an accessible name, the lane, the visible origin and limit, and the saved selection.
Keep the selection between frames. If an edit moves the selected item, update its timestamps with the snapshot.
Use ID zero for no selection. Each `Timeline_Item` needs a unique nonzero `u64` ID, a start, an exclusive end and a label.
Use signed `i64` ticks in one unit, such as frames or nanoseconds. Give each interval a positive duration.
Prepare disjoint intervals in time order outside the frame. The widget skips earlier intervals by binary search.

The lane fills the available width. Use `ui.next` to set its size.
The visible range includes the origin and excludes the limit. A reversed or empty range shows no items.
A `Timeline_Selection` with a nonzero ID requests a change. Its `start` and `end` are the original bounds, even for a clipped item.
For a profiler, use `i128(event.end) - i128(event.start)` to inspect the full duration.

The widget builds at most one interval box per measured pixel across the lane, plus spacers for gaps.
Before the first layout, the window width bounds the work. Binary searches skip intervals covered by one pixel.
That pixel represents the selected interval if present, or the first interval otherwise. Click it to select its representative.
Use the arrow keys to reach another interval in the same pixel.

Click an interval or press Tab to focus the lane. Left and Right select adjacent visible intervals.
Home and End select the first and last visible intervals. The keyboard can select intervals narrower than one pixel.
The lane exposes a list box with named options. By default, selection reverses foreground and background colours.

For a table with external labels, pass `options = {bar_color = phase_color, hide_labels = true}` as the last argument.
Both fields are optional. A zero alpha uses the theme. Trame blends other colours over the lane and chooses contrasting text.
Selection outlines a coloured bar. Below four pixels, a contrasting mark crosses the centre of the bar instead.
If the bar blends into the track, Trame adds a permanent outline and reverses the selection colours.
For these low-contrast bars below four pixels, Trame adjusts the fill to reach a contrast ratio of at least 3:1 against the track.
Hidden labels remain available to screen readers.

Run `./build/run_tests data_views` for the [editor and profiler tests](../tests/data_views/timeline_test.fm).

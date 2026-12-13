# Long Markdown previews

The table frame alone owns its corners. The row group, scroll box and rows must be square:
the painter otherwise borrows a matching ancestor's radius. Keep vertical padding inside the cells
so the first and last backgrounds meet the frame even with a rounded theme.

Plume owns the scroll box and synchronises it with the editor. A nested virtual list takes the wheel,
focus and selection from the document. Use only its height index. Prepare the index and list metadata
on the parsing worker. The UI owns the resulting document after transfer.

Use the original block number for keys and the original fence ordinal for diagrams. Keep one renderer.
A list can start above the viewport. Cache the number of digits per indentation level across its whole run.
Reserve the widest digit at display size. Changing the zoom must not measure every list item again.

Keep heights in text-size units. After a resize, old measurements are estimates until those rows appear.
Measure the previous visible wrappers before finding the next range. Correct both offset and target for
changes above the first visible block. Respect a held scrollbar and an explicit jump to the end.
An unmeasured document needs only an estimated extent, not a hidden first layout of every paragraph.

Declare selection rows on the document's parent. Retain at most the two selected endpoints outside the
normal range. Copy reads intervening text on demand, without building boxes or exposing Markdown syntax.

## Centred reading column

Tower and Plume keep widths in logical pixels before document zoom. Their scroll boxes stay full width.
Place two splitters over the gutters, outside the scrolling content. Each moves half the width change.
Use the existing splitter for capture, keyboard and accessibility. A narrow window clamps only the layout.
Do not persist the clamp. Save the preference on release or a completed keyboard action.
In a split narrower than the preference, start an inward drag at the visible width. Hide the handles
only when there is no grip space or the column cannot shrink to a legal width.
The grips are the only visible resize affordance. A border colour disappeared on Plume's light canvas.
Use opaque ink at 3:1 contrast or better. Align both edges to physical pixels to avoid two half-covered columns.

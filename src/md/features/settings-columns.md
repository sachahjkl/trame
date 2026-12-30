# Settings control columns

The generated settings page gives flexible inline controls a common left and right edge across its visible sections.
A switch or another fixed-width control does not set the column width. Custom controls and theme cards stay below their labels.
Standalone setting lines keep their own layout.

Each flexible row supplies its useful minimum and its title and reset widths to the shared [UI form column](form-row.md).
Use the full reset width when a reset can appear. A value change must not affect these constraints.
The common right edge is the innermost right edge of the rows that can fit inline, including rows inside cards.
Pick the preferred width within the room these rows share. If a control needs more than that room, put it below its title.
An individually stacked row does not constrain the inline column. If a segmented control cannot fit below its title either, use a dropdown.

Pass the page's room after its sidebar, margins and scrollbar. The form column accounts for the cards inside that room.
This gives new settings a column on their first build without a scan of the preference registry.

Use the page title and controls to explain the scope. Keep a group note when it adds a consequence,
such as clearing all shortcuts or aliases in a field.

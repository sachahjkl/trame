# Settings control columns

The generated settings page gives flexible inline controls a common left and right edge across its visible sections.
A switch or another fixed-width control does not set the column width. Custom controls and theme cards stay below their labels.
Standalone setting lines keep their own layout.

Each flexible row supplies its useful minimum and the space left after its title, gaps and reset button.
Use the full reset width when a reset can appear. A value change must not affect these constraints.
The common right edge is the innermost right edge of the rows that can fit inline, including rows inside cards.
Pick the preferred width within the room these rows share. If a control needs more than that room, put it below its title.
An individually stacked row does not constrain the inline column. If a segmented control cannot fit below its title either, use a dropdown.

Collect the constraints when the page emits each row. Resolve the widths and axes of the built rows before layout.
The same value box holds a flexible control in both positions, so moving it does not change its widget key.
Use the page's room after its sidebar, margins and scrollbar. Account for card insets before choosing the common edge.
This also gives new rows a column on their first build. Do not scan the preference registry to size the column.

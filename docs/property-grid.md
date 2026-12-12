# Edit several objects

Run `./build/trame build property_grid -debug`. Open `build/property_grid`.
The [example](../examples/property_grid/panels/panels.fm) edits two Designer cards and two settings profiles.
Each panel owns its selection and undo record.

Press Tab to reach Width. Press Enter. Type 24. Both cards preview 24 em.
Press Escape to restore 10 and 20 em. Repeat the edit and press Enter to commit.
Select Undo to restore both widths. In Advanced settings, choose a mode and select Apply.

## Bind the selection

1. Use `#run designer.schema_of(T)` and `designer.session_init` for each object of type T.
2. Keep the sessions and the `[]designer.Property_Target` slice alive. Give each object a unique, permanent, nonzero ID.
3. Sort the targets by increasing ID. Call `designer.property_select(&selection, targets)` when the selection or external values change.
   An invalid selection returns false and clears the binding. Before closing a session, remove its target and refresh the selection.
4. In the build, call `designer.property_grid("cards", &grid, &selection, order)`.
   Omit `order` for schema order. Otherwise, supply distinct field indices in display order.
   To translate or reorder sections, change their titles or this order. Keep the schema names and indices stable.

The grid uses Designer labels, sections, ranges, units, enum variants and hidden or read-only flags.
It edits strings, booleans, enums, f32, f64 and integers within the signed 64-bit range.
Use the same schema for every session. For large selections, prepare the selection summary on an isolated model before handing it to the UI.

## Handle events

- **Begin** identifies the field by name. Mixed values have no common initial draft.
- **Preview** gives a typed value. While `grid.valid` is true, use `grid.preview` to draw the selection.
  Preview strings belong to the editor. Copy them before the next edit if you need to keep them.
- **Invalid** removes the preview and keeps the editor open. Check the syntax, field range and storage width.
- **Cancel** removes the preview. Changing selection or hiding the active row cancels the draft.
- **Commit** transfers ownership of `event.change`. Call `designer.property_apply(&selection, &event.change)`.
  On success, store the entire change as one undo record. On failure, discard it.
  The function checks every target and expected value before writing. It updates session dirty flags and the selection summary.

Use `designer.property_apply(&selection, &change, true)` to undo. Omit the last argument to redo.
Supply the original targets in ID order. Keep this history in the caller. Do not also record individual session edits.
Call `designer.property_change_destroy(&change)` once per discarded record.
When the panel closes, call `designer.property_cancel(&grid)` before destroying its sessions.

Run `./build/run_tests designer` with the native text library available.
Inspect `build/session/property_grid/preview.png` for the high-contrast keyboard preview.

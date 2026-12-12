# Example catalogue

Open **Catalogue** in Showcase or Designer. Select an example. Change its checkbox to edit the live preview.
**Reset** restores the initial values. **Copy source** copies the entire module, including both branches of the option.

Save the module in its own folder. Keep one zero-initialized `State` per example.
Call `setup(&state)` once. In a column, call `build(&state, option)` each frame.
Before resetting or closing the example, call `teardown(&state)`.

Keep the command state at a stable address. The command set borrows its model and command table.
The toolbar uses `session.stats` by default. To show `project.files`, set `state.model.fixture = 1`.
Set `state.model.language` to 1 for French or 2 for doubled labels.
The availability callback blocks both toolbar and direct activation when the document is unavailable.
The geometry matrix calls `catalogue.preview` to exercise the same example without the host navigation.

The [catalogue](../examples/catalogue/catalogue.fm) owns the active example.
`reset` selects and initializes an entry. `build` returns the requested clipboard text.
`destroy` releases the active example. The [entry records](../examples/catalogue/records/records.fm)
supply the controls and source for these modules:

- [Command](../examples/catalogue/command/example.fm)
- [Field](../examples/catalogue/field/example.fm)
- [Dock](../examples/catalogue/panels/example.fm)
- [Log](../examples/catalogue/journal/example.fm)
- [Diff](../examples/catalogue/comparison/example.fm)
- [Properties](../examples/catalogue/properties/example.fm)

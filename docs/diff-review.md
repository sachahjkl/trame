# Review a diff

Use `trame:diff` for a patch review or a settings comparison.
[The example](../examples/diff_review/main.fm) shows both in one window.

Prepare a `diff.Doc` with `diff.doc_set` on a worker. Publish the document and its `diff.Revisions`
together. Give each source revision a unique ID, including the file identity. Change the ID when its content changes.
Use one document per file. Keep the document alive through selection and copy. Call `diff.doc_destroy` after its last use.

Pass a numbered unified patch with `@@` headers. A bare `diff.between` result has no source numbers or hunk boundaries.
The parser assigns one-based hunk numbers. `Line.no_newline` marks the preceding source line without adding a row.
`doc_set` also prepares `Line.split_row`, the zero-based split row for each parsed line.

Keep a `diff.Review` per viewport. Pass the same state and widget ID when switching between `.Stacked` and `.Split`.
`selected` indexes the parsed lines, not the displayed rows. Scrolling does not change it.
A new document version or revision pair resets navigation.

```formula
action := diff.review_view("###patch", &state, revisions, &doc, layout, {max_bytes = 4096}, stage = true)
```

- Press Tab to focus the view. Press Up or Down to select a row. Gaps are skipped.
- Press Left or Right to select the old or new side. You can also click a line number.
  The `.Select` action gives the hunk, side and source line. A blank side has no source.
- Press Enter to request `.Open` for the chosen side and its one-based source line.
- If `stage` is true, press Space to request `.Stage` for the selected hunk.
  Before applying the change, call `diff.stage_current(action, current_revisions)` with the live pair.
  If either revision changed, discard the request.
- `.None` means no action. The widget never opens a file or changes the index.

Each side clips long lines independently. Set `max_bytes` to limit shaping and copying to a UTF-8 prefix with an ellipsis.
Signs and a selection outline distinguish changes without color. Text selection and copy use the same renderer as `diff.view`.

Run `nix develop -c ./build/run_tests diff` with the native text library installed.
The high-contrast test writes `build/session/settings_contrast/settings.png`.

# Tags and recipients

Keep one zero-initialized `ui.Token_Field` per editor. Call `ui.token_field_destroy(&field)` when the editor closes.
Give each `ui.Token_Item` a unique nonzero ID. Keep that ID stable across list changes.
The field displays the last three items and counts the others.

```formula
result := ui.token_field("###tags", &field, tags, {
    name = "Tags", remove_label = "Remove", overflow_label = "Split the list",
    validate = proc(text: string) -> string { return len(text) > 10 ? "Tag too long" : "" },
})
```

Supply translated labels. The field uses the name for its accessible name and placeholder.
For recipients, pass the recipient list and an address validator. Return an empty reason for a valid address.
See [both working examples](../tests/scenarios/token_field_test.fm).

- On Enter, the field splits the draft at commas, semicolons and line breaks. It trims spaces and skips empty values.
  Rejected text stays editable. Escape leaves the draft and drops focus.
- Paste submits a separate batch. It preserves the draft. The field reads window preedit.
  For an external input method, set `composing` until it commits or cancels.
  The field queues paste during composition. Losing focus cancels the queued paste.
- Read `result.candidates` in order. Copy each accepted `text` into application storage before the frame ends.
  The first rejection appears below the draft. Read each `reason` to report all rejected values.
  A batch over 8192 bytes or 128 nonempty values sets `result.overflow` and returns no candidates.
- In an empty draft, press Backspace twice to remove the last item. Alternatively, activate its removal button.
  If `result.remove` is nonzero, remove the item with that ID. Apply changes and request a frame with `ui.keep_animating()`.

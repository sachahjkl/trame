# Edit text through AT-SPI on Linux

`ui.line_edit` and `ui.text_edit` handle `org.a11y.atspi.EditableText` requests.
The interface applies to visible, enabled, writable text inputs, search inputs and multiline inputs.
Password fields exclude it, even when the user reveals the password.

| Method | Effect |
| --- | --- |
| `SetTextContents(text)` | Replace the entire value. An empty string clears the field. |
| `InsertText(position, text, length)` | Insert up to `length` UTF-8 bytes. Use `-1` for the whole string. |
| `CopyText(start, end)` | Copy the range without changing the selection. This method has no return value. |
| `CutText(start, end)` | Copy the range. Delete it after confirmation if the focused field, revision and selection still match. |
| `DeleteText(start, end)` | Delete the range without changing the clipboard. |
| `PasteText(position)` | Request clipboard text. Insert it at the specified position when it arrives. |

Positions count Unicode scalars from zero. The end is exclusive.
For `Aé🙂B` with a combining accent, `[1, 3)` selects the accented letter.
Position 2 splits the letter. The adapter rejects that position.
An insertion length that splits a UTF-8 sequence also fails.

A true reply means the adapter accepted the request. The widget checks the published text again before applying the edit.
Wait for the updated value before sending another edit to the same field.
Each change takes one undo step. Single-line fields convert line breaks to spaces.
Paste uses the field's paste policy. If the buffer changes before the clipboard answers, the widget discards the answer.

## Custom trees

Publish `.Set_Value`, `.Replace_Selected_Text` and `.Set_Text_Selection` with the field's value and text runs.
Read `.Text_Edit` requests from `ui.a11y_requests()` for grafted trees.
For `.Set_Value`, replace all text with `request.value`.
For `.Replace_Selected_Text`, resolve `request.sel` against the published runs in the target tree.
The two pairs contain the run ID and grapheme index for each endpoint.

Use `request.edit` to choose `.Replace`, `.Copy`, `.Cut` or `.Paste`.
For `.Replace`, insert `request.value` in place of the range. An empty string deletes the range.
If you read `platform.a11y_take_request` directly, copy the value before the next call.

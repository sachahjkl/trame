# Wizard

Use [the import and installation example](../examples/wizard/main.fm) for ordered choices.
For progress after a job starts, use the stepper.

Keep one zero-initialized `ui.Wizard` beside each draft. Build the fields for `page` (zero-based).
Call `ui.wizard_changed(&steps)` after an edit. This cancels the pending check.
Keep earlier choices on Back. If a change affects a later choice, clear that choice explicitly.
For example, changing the selected programs invalidates licence consent.

Call `ui.wizard(id, &steps, labels)` after the fields. Give each instance a stable ID.
Supply Back, Next and checking labels. On the last page, name the final action instead of Next.
Use Tab and Shift+Tab to move focus. Press Enter to activate a button.

- `wizard_next` returns a `.Validate` event once. While validation runs, Next stays disabled.
- `wizard_back` cancels the check and returns `.Back` with the destination page. The first page has no Back button.
- The widget calls both functions. For commands outside the widget, call them directly.

For a slow check, send a draft snapshot and the complete event to a worker.
Route the reply to the same live wizard on the interface thread. Discard replies for closed instances.
Call `ui.wizard_reply(&steps, request, valid, page_count)` with a fixed positive page count.

| Result | Action |
| --- | --- |
| `.None` | Ignore the obsolete or duplicate reply, including its error text. |
| `.Rejected` | Show the error on the current page. |
| `.Advanced` | Build the new page on the next frame. |
| `.Finish` | Submit the draft once. Navigation ends here. |

[Tests](../tests/examples/wizard_test.fm) cover keyboard import, installation in high contrast and 10,000 return trips.

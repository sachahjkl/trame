# Inspector

Use `ui.inspector` to explore a graph one level at a time. Use a plain indexed tree for a hierarchy you already have.

[The example](../examples/inspector/main.fm) inspects an HTTP response and the Markdown document in its body.
The response exposes its headers on demand. The document exposes parsed blocks, then their source lines.

## Source and order

1. Give each immutable source its own `ui.Inspector_Model`. Set `source.root`, `source.children`, `source.data` and the translated `source.cycle` label.
2. Give each field an object ID, display label and branch flag. Zero is a valid object ID.
3. Return only immediate fields from `children(data, object)`. Temporary slices and labels must last until the worker resets its temporary allocator.
4. Call `ui.inspector_order(&model, nil)` for the root. Transfer each batch of `view.changes` to the same worker in order.
5. Call `ui.inspector_order(&model, batch)` there. Publish the result only when no newer batch is pending.

The worker copies labels and caches children per occurrence. A reference to an ancestor becomes a leaf with the cycle label.
Sibling references to one object expand independently. A closed branch keeps its state. The worker skips that branch's children.

## View and ownership

Call `choice := ui.inspector("###details", &view, &order)` once per build.
The widget records `Tree_Expansion` changes through `Tree.expansions`. The worker must never read the live tree.
Swap the change array with an empty array before submission. The example uses one outstanding task per panel.

Press Tab to focus the tree. Press Right to expand a branch or enter its first child.
Press Left to collapse a branch or return to its parent. Enter and Space toggle branches or choose leaves.
If `choice.chosen` is true, use `choice.object` for the source ID and `choice.row` for the occurrence ID.

Call `ui.inspector_order_destroy` on superseded and discarded orders. Each order borrows the model's labels.
Call `ui.inspector_destroy` when the view closes. After the last read and order, call `ui.inspector_model_destroy`.
Keep the source alive until then. Use the same persistent allocator for all model operations.
Replace the view and model together when the source changes.

## JSON

Keep a `ui.JSON_Inspector` at a stable address. Each view has its own task slot and document.
Call `ui.json_load(s, &v, text, options)` once per source change. It copies the input before returning.
The worker parses the snapshot. The default options accept strict JSON.
While `v.loading` is true, show a progress message. If loading ends with a nil document, show the original text.

If a shared read already owns the text, call `doc := ui.json_parse_owned(text, read)` on its worker.
Pass a string allocated with `os.heap_allocator()`. On failure the caller still owns it.
On success, transfer the document to `ui.json_attach(&v, doc)` on the interface thread.
For an undelivered result, call `ui.json_release(doc)` instead.

When the document is ready, build the view:

```formula
_ = ui.json_path(&v, "JSON path")
ui.next({width = ui.fill(), height = ui.fill()})
_ = ui.inspector("###details", &v.view, &v.document.order)
ui.json_apply(s, &v)
```

The optional path returns true when a click moves focus to an ancestor.
The order maps rows to tape indices. The tape preserves duplicate keys and number spelling.
For custom labels, pass `{build_label = paint, label_data = &v}` as the fourth argument to `ui.inspector`.
The tree calls `paint(data, row_index)` inside each visible row. It retains the original label for accessibility.
Use `ui.json_label(text)` to limit display text to a valid UTF-8 prefix of 256 bytes plus an ellipsis.
Read the full value from the tape for copying.

Call `ui.json_inspector_destroy(&v)` before freeing the view or changing its host state.
It cancels delivery. Pending work retains the document until it releases its reply.

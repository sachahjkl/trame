# markdown: Markdown in a window

`#import "trame:markdown"`. Shows Markdown as people and models write it in a chat, a note or a reply: headings,
paragraphs, bullet and numbered lists (nested by indent), quotes, rules, tables, fenced code, and inline `**bold**`,
`*italic*`, `` `code` ``, `~~strike~~`, `[links](https://example.org)` and bare web addresses. Each block is a `ui.rich_paragraph`
(selectable, its links answer the pointer and the keyboard). For Markdown to HTML (a site), see `site.render_markdown`.

```formula
doc: markdown.Doc                                   // the program keeps it: one per text shown
cfg := markdown.View_Options{prose = my_font, link = proc(user: rawptr, url: string) { platform.open_url(url) }}
markdown.view(&doc, "note", text, cfg)              // at each build
markdown.doc_destroy(&doc)                          // when the text is no longer shown (none needed in an arena)
```

## Long previews in an existing scroll box

On a worker, call `markdown.viewport_prepare(&doc, source)` once per revision. Keep the source alive.
Transfer the prepared document to the interface thread. Use one document per viewport.

```formula
if ui.parent(scroll) {
    first, last := markdown.viewport(&doc, "preview", scroll, options, size = 18)
}
```

Give the document the full vertical content of a clipped scroll box with vertical overflow.
The result is the half-open block range with overscan. The default margin is half a screen on each side.
Pass `overscan` in frame pixels to change it. Up to two additional blocks keep selection endpoints alive.
Keep the ID stable across zoom and width changes. Call `markdown.doc_destroy` when the preview closes.

For other variable-height content, use a dedicated `ui.Virtual_List` as a height index.
Call `ui.vlist_index_reset(&index, count, estimate)` on the worker. Use a positive estimate.
Call `ui.vlist_place(&index, i, height)` when a row has a measured height. Use the same units for both.
Read offsets with `ui.vlist_row_top` and locate rows with `ui.vlist_row_at`.
While `ui.scrollbar_thumb_held(ui.current_state(), scroll)` is true, let the pointer control the offset.
Free the index with `ui.vlist_destroy`.

## The cache: a text is read when it changes

`Doc` keeps the blocks of the text it was given with where that text lies and how long it is. `view` (or `read`)
reads nothing when it is the same text; when it grew in its place (an answer that streams into its buffer) only its
last block is read again, from where it starts. With a matcher, an append resumes at the last open standard Markdown block.
Any replacement source or matcher reads the whole text again. Each block's joined text, its inline
runs, a code block's highlighted runs, a table's cells and its columns' widths are made once, and again only when what
they are made with changes (the colours, the faces, the sizes). So a long document costs nothing at each frame but its
boxes: no parse, no highlight, no measure.

The text is the program's: it must live, at the same place, as long as the doc shows it. A text that changes in its
place without growing (an edit) must be given at a new place or with another length, or the doc says it is the same.
`Doc.alloc` (zero: `context.allocator` at the first read) holds what the doc makes; `Doc.parses` counts the reads. A doc
once read does not move: the program keeps it where it made it (a `new` one in a map, a field).

| Procedure | What |
|---|---|
| `view(doc, id, src, o, size = 0)` | shows `src` in the current column; `id` keys its boxes; `size` the text's (0: the current one) |
| `read(doc, src)` | the blocks of `src`, read only when it changed |
| `block_lines(doc, n)`, `block_text(doc, n)` | a block's lines as written, its text as shown |
| `block_runs(doc, n, base, inline)` | its cached inline runs, including the written task marker as the first run for a task item |
| `code_runs(doc, n, base)` | a code block's runs, its language (`syntax.language` of its fence's word) in the theme's colours (`ui.code_runs`), kept |
| `table_of(doc, n, header, body, inline)` | a table block's `Table`: its rows of runs, its columns' alignment, kept |
| `table_measure(t, rich_context, em, pad)` | the widths of its columns, measured only when the faces or sizes changed |
| `table_cell(t, row, col)`, `table_html(t)` | a cell's runs; the table as HTML for the clipboard (a plain grid that takes the style of where it is pasted) |
| `marker_widths(doc, measure, face, size, least, gap, task_min)`, `list_marker_widths(blocks, ...)` | the marker column width, with room for the widest number and the minimum width of a task marker |
| `inline_runs(text, base, &runs, inline)` | the inline Markdown of one text as `ui.Rich_Run`s (no copy of the text) |
| `doc_destroy(doc)` | frees what the doc holds |

The code run cache uses the active code palette, including each colour's alpha. A change to opacity invalidates the cache.

## What the program decides: View_Options

Every field may stay zero.

| Field | What |
|---|---|
| `prose`, `face`, `mono` | the text's face, the tables', the code's (0: the current face, `prose`, `ui.mono_font`) |
| `prose_scale`, `line_ratio`, `cell_scale` | the text's size and the height of its lines, the tables' size, of the size `view` is given |
| `table_fill` | Shares spare width equally across the columns. The default (`false`) keeps their natural widths. |
| `colors` | `Colors`: text, headings, quotes, list markers, quote rails, code, and table header text, header fill, frame, stripes and rule. Alpha 0 uses each color's default. |
| `user` | what the procedures are given |
| `link(user, url)` | a link clicked or chosen with Enter (nil: links open nothing). The target is as written: a program checks it before it hands it to the system |
| `link_context(user, url)` | a right press on a link, including any visible line of a wrapped link. The callback receives the target as written |
| `image(user, id, image: Image)` | builds the visual for an inline image, before its clickable caption (nil: the caption alone) |
| `custom_block(user, id, block: Custom_Block)` | replaces the display of a matched line (nil: its literal text and optional link) |
| `code(user, id, c: Code)` | a fenced block, built in its place: its language, text, highlighted runs, whether its fence closed, a version for `rich_paragraph`, its number among the fenced blocks (`fence`: a diagram laid out ahead is found by it) (a diagram, a header with a copy button). nil: `code_block` |
| `diagrams` | `^Diagrams`: a closed ```` ```mermaid ```` block shows its diagram (below). nil: its text |
| `frame(user, box, kind)` | paints the table or code frame (nil: square with its colour from `Colors`). The table's interior clip follows `box.radius`. |
| `rule(user, id)` | a rule (nil: `ui.hline`) |
| `table_corner(user, table, source, size)` | built in a table's top right corner while the pointer is on it, over its rows: a copy button (`table_html`, `source` its lines) |

Use `ui.menu_open(id, ui.mouse_pos())` in `link_context` to open a menu for the target.
Build the menu after the Markdown view. Copy the target if the menu needs it after the document changes.
The right press uses `ui.context_take` and does not activate the link.
If the pointer is outside a link or the callback is nil, the parent can take the press.
This applies to both `view` and `viewport`, including links in table cells.

## Custom blocks

Set `Doc.match_block` before calling `read`, `view` or `viewport_prepare`. A nil matcher leaves Markdown unchanged.
After a matcher change, prepare a viewport again, even if its source is unchanged.

```formula
doc.match_block = proc(line: string, allocator: Allocator) -> (markdown.Custom_Block, bool) {
    if !strings.has_prefix(line, "@note ") { return {}, false }
    text := strings.clone(line[6:], allocator) or { return {}, false }
    return {text = text}, true
}
```

The matcher receives a complete source line with its indentation and without CR or LF.
A line at the end of the source is eligible without LF. Trame can match it again as it grows.
Fenced code and lines inside a Markdown span that starts on an earlier line are not candidates.
The matcher decides what its syntax accepts, including indentation and escaped forms.
An accepted line stands alone and cannot open a Markdown span.

Allocate output strings with the supplied allocator. Trame copies the result into document storage and releases the work memory.
The same document lifetime rules apply to custom blocks, including documents in an arena.
Do not keep borrowed result strings across a change to the source or matcher.

A match is a `.Para` block with `custom = true`. `block_lines(doc, n)[0]` gives the original line.
`block_text` and `block_runs` use `custom_block.text` once and do not interpret it as Markdown.
A nonempty `custom_block.target` makes the text a link.

Set `View_Options.custom_block` to replace the default paragraph. The renderer borrows the ID and the strings for the call.
The ID uses the document ID and the source line's byte offset. It stays the same as the viewport scrolls.
The default paragraph supports selection, find and link actions.
A replacement renderer controls its visible selectable text. Viewport copies across unbuilt blocks use the literal text.

## Images

Use `![alt](https://example.org/image.png)` for an image with a clickable caption. If the alt text is empty, the caption uses the file name.
The caption uses `link` and `link_context` with the original target. The text before and after the caption keeps its place.
The caption appears once in the runs returned by `block_runs`.

Set `View_Options.image` to build the visual. `Image` holds the original `url`, the `alt` text and the displayed `label`.
The callback borrows these strings and its ID for the call. The ID uses the document ID, block number and image occurrence.
For a table cell, the ID also includes the row and column.
Build the visual within the available width. Leave its text unselectable to keep the caption as the only copy text.
If the visual has its own action, give it an accessible name and handle its input in the callback.
Trame does not load the image. Keep the loading and texture state in the program.

The viewport builds images in its visible range, overscan and retained selection endpoints.
It measures the height of the visual with the block. The callback can stop running while a block is outside these ranges.

## Tables

A table is the lines that start with `|`; a second row of `-` and `:` is its separator, and says each column's
alignment (`:--`, `:-:`, `--:`). Its first row is the header, under a rule; every other row is shaded. Each column is as
wide as its widest cell on one line, no wider than `TABLE_COL_MAX_EM` (its words wrap past it) and never narrower than
its longest word; a table wider than its place scrolls sideways (the wheel sideways or Shift+wheel, a bar under it, a
fade on the side that hides more).

Set `colors.table_header_fill` to a `ui.Color` to paint behind the header text. Machined shades the header band. Flat
uses the fill color directly. If alpha is 0, the header shows the frame background. The rule and body stripes keep their
own colors.

Set `table_fill = true` to share spare width equally across the columns. Rounding the cumulative shares makes the last
column reach the frame's inner edge. If the columns are wider than the frame, the table still scrolls sideways.

## Lists and code

A list item's marker sits in a column as wide as the widest of its list and level, so the items' text stays in one
column. A list item that starts with `[ ]`, `[x]` or `[X]` shows an empty or checked square instead of its bullet
or number. The square is read-only. Copy and find use the marker as written. Wrapped lines start at the item's text column.

A code block that is still being written (no closing fence yet) is shown as it grows; `Code.closed` says when it
is done (a program draws a diagram only then).

## LaTeX equations

Set `app.diagrams.math_layout = mermaid.math_layout` before the first view. Use the same `Diagrams` lifetime as for Mermaid.
The two layout callbacks work independently. Both use the native `mermaid` feature.

In paragraphs, headings, quotes and list items, use `\(…\)` or `$…$` for inline math.
Use `\[…\]` or `$$…$$` for a centred equation. A display can span lines in the same paragraph.
Inline code and fenced code stay literal. While the worker runs, or if it rejects an equation, the view shows the source.
Copying a formula includes its delimiters. See [the renderer limits](diagrams.md#mermaid-latex-equations).

## Mermaid diagrams

A program that gives `View_Options.diagrams` sees each closed ```` ```mermaid ```` block as its diagram
([src/md/features/markdown-diagrams.md](../src/md/features/markdown-diagrams.md)). The block shows its text until the
layout answers; a block still being written and a text that is no diagram stay text.

```formula
app.diagrams = markdown.Diagrams{layout = mermaid.layout}   // kept by the program: it does not move once used
markdown.view(&doc, "note", text, {diagrams = &app.diagrams})
markdown.diagrams_destroy(&app.diagrams)                    // at the end; a layout still running is dropped
```

- **`Diagrams`**: `layout` (a `Diagram_Layout`: `proc(text, theme) -> (svg.Document, why)`, `theme` Mermaid's name, run on a
  chore, never on the interface's thread; `mermaid.layout` is trame:mermaid's), `kept` (the bound, 0: `DIAGRAMS_KEPT`, 32). One
  entry per text and theme; at the bound the one drawn least recently goes. `markdown` does not
  import `trame:mermaid`: a program links the native library only when it gives `mermaid.layout`.
- **`diagram_of(ds, text, theme = nil) -> ^Diagram`**: during a build, the entry of `text` in `theme` (nil: the State's,
  `ui.diagram_theme`), its layout asked of the chores the first time. `Diagram.pending`: not laid out yet; `Diagram.why`: why it is no diagram; else
  `Diagram.doc`. nil: no layout, or outside a build.
- **`diagram_block(id, c, o)`**: a mermaid block as `view` builds it: its diagram at the text's size (`DIAGRAM_FONT_PX`),
  centred, scrolling sideways when wider than the column, else `code_block`. A program's own `View_Options.code` calls it for its mermaid
  blocks (`is_mermaid(c.lang)`).
- **`diagram_view(id, preview, d, face = 0, o = {})`**: a laid-out diagram in a `ui.preview`: fitted to its box, then
  zoomed and moved. Its unit at 100 % is its size beside the text.
- **The theme.** `ui.set_diagram_theme(state, t)` (the standard preference `appearance.diagram_theme`) gives every
  diagram a `ui.Diagram_Theme`: `.Program` follows the program's lightness; `.Light`, `.Dark`, `.Neutral` and `.Forest` are
  Mermaid's themes. Each uses a square background (`DIAGRAM_BACKGROUND`) with a margin of `DIAGRAM_PAD_EM`.
  This keeps the contrast in a program with a different theme. `Diagram.theme` names the active theme.
  `Diagram.backed` indicates whether the diagram has its own background. `diagram_theme_resolve(t, dark)` resolves `.Program`.
- **`diagram_theme_dropdown(id, &theme) -> bool`**: a viewer's choice of the theme of the diagram it shows; the program
  keeps `theme` and gives it to `diagram_of`.

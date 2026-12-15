# Diagrams: the `svg` and `mermaid` packages

A diagram is drawn by the toolkit itself, in its paths and its fonts: no browser, no image.

## svg: a drawing in SVG

`svg.parse(text)` reads a drawing into shapes (paths in the drawing's coordinates, with their fill, stroke, width and dashes)
and texts (a line each, with its pen, anchor, size and weight). `svg.draw_doc(dc, &doc, at, scale, o)` draws it with
its top-left corner at `at`, `scale` screen pixels per unit of its viewBox; `svg.size(&doc, scale)` is its size there.
`svg.destroy(&doc)` frees it.

To adjust a group's items during parsing, pass `group = visitor` to `svg.parse`.
The parser calls the `svg.Group_Visitor` for each `g` with a class attribute, from inner groups to outer groups.
The visitor receives the class string and a mutable slice of items. Use the slice only during the call.

```formula
doc, ok := svg.parse(text)
defer svg.destroy(&doc)
bold := font.styled_face(dc.fonts, regular, true, false)
svg.draw_doc(dc, &doc, b.rect.min, scale, {regular = regular, bold = bold})
```

It reads what diagrams and icons use: `svg`, `g`, `path` (every command, arcs too), `rect` (rounded), `circle`, `ellipse`,
`line`, `polyline`, `polygon`, `text` and `tspan`, markers (an arrowhead at a line's end, turned to it), `transform`,
`fill`, `stroke`, `stroke-width`, `stroke-dasharray`, the opacities, `font-size`, `font-weight`, `text-anchor` and the
`style` attribute and style sheets. `draw_doc` uses each gradient's first stop colour. It skips filters, images and clips. The paths are built at the screen's scale: curves are smooth and strokes as wide as the scale makes them at
every zoom. `Draw_Options.recolor` turns the drawing's colours into the program's (its theme).

`svg.raster(&doc, scale, fonts, o, background)` draws into a CPU `paint.Canvas`. Use `paint.to_rgba8` to copy it or
`paint.png_encode` to save it. Text uses glyph outlines from the options' faces. Rasterization skips glyphs without outlines.

Rasterization also supports these effects:

- Local linear and centered radial gradients on fills and strokes, with up to 64 stops. Use
  `gradientUnits="objectBoundingBox"` (the default) or `gradientUnits="userSpaceOnUse"`. Stops support `stop-opacity`.
- `clipPath` with shapes such as paths and rounded rectangles. Apply it to a group or to a shape.
- Isolated group opacity and nested shadows. A shadow uses `feGaussianBlur in="SourceAlpha"`, `feOffset`,
  `feComponentTransfer` with a linear `feFuncA`, then `feMerge` with `SourceGraphic`.
- Stroke caps from `stroke-linecap`: `butt`, `round` and `square`.

Rasterization skips unsupported filters and unresolved references. It limits the canvas to 16 million pixels and
returns an empty canvas if the dimensions exceed the limit. Temporary surfaces use a separate budget. If an effect
exceeds it, the source draws directly.

```formula
c := svg.raster(&doc, 2, &fonts, {regular = regular, bold = bold}, background = {1, 1, 1, 1})
defer paint.canvas_destroy(&c)
platform.clipboard_set_image(win, {rgba = paint.to_rgba8(c, context.temp_allocator), size = {c.width, c.height}})
```

## mermaid: a diagram's text

`mermaid.diagram(text, theme)` lays out a [Mermaid](https://mermaid.js.org) diagram (flowchart, sequence, class, state, ER,
gantt, pie, mindmap, timeline, git graph, and more) and gives the drawing `svg.draw_doc` draws; `why` says what is wrong
with a text that is no diagram. `mermaid.to_svg` gives the SVG itself.

For an opaque flowchart label on a solid node, `mermaid.diagram` checks the contrast against that node's fill.
Below 4.5:1, it chooses black or white, whichever gives more contrast. It keeps readable label colours.

The layout is [merman](https://github.com/Latias94/merman)'s (Mermaid's parser, layouts and SVG in Rust, MIT or Apache-2.0; native/mermaid), built by `tools/trame build_native` (its part `mermaid`) into
`build/native/trame_native.lib` (`libtrame_native.a` on Linux), which the package links. A program that has a Rust library of
its own builds `trame_mermaid` into it (`trame_mermaid = { path = "…/native/mermaid" }`, its `trame_mermaid_*` functions stay
exported) and builds with `-define:MERMAID_NATIVE_LINK=false`, as for the text backend.

### A graph laid out in another direction

A flowchart says its direction on its header (`flowchart LR`); a class, state, ER or requirement diagram on a line of its
own (`direction LR`). `mermaid.diagram(text, theme, direction = .Left_Right)` lays the same diagram out another way:
`.Top_Down`, `.Left_Right`, `.Bottom_Top`, `.Right_Left` (`.Text`: as the text says). `takes_direction(text)` says whether
its kind has one, `direction_of(text)` which one its text says, `with_direction(text, d)` gives the text rewritten.
merman lays a diagram out as Mermaid does (dagre by default; `layout: elk` with ELK). Its labels are SVG text in
Mermaid's classic look, and its colours are in a style sheet, which the svg package reads.

A layout takes time in proportion to the diagram: a program that lays one out again while it shows it (a viewer where the
person picks the direction) does it in a task (`ui.task`) and keeps the result.

### In Markdown

`mermaid.layout(text, theme)` is `diagram` as `markdown.Diagrams.layout` takes it: a program gives it, and every closed
Markdown code block marked `mermaid` becomes a diagram, laid out on a chore and kept
([markdown.md](markdown.md), "Mermaid diagrams").

## mermaid: LaTeX equations

Call `mermaid.math_layout(text, display)` on a worker. Pass `true` for display style or `false` for inline style.
The same native `mermaid` feature provides MathRa and its STIX Two Math font.
The drawing contains paths and rules. Set `svg.Draw_Options.recolor` to draw them in the text colour.

The drawing's coordinates and `ascent` are in em. Pass the font size in pixels as the SVG scale.
For inline math, place the drawing's top edge at `baseline_y - ascent * scale`.
On success, free the drawing with `svg.destroy`.
On failure, `why` describes the problem in temporary memory.
The renderer rejects invalid LaTeX, input over 4,096 bytes, and drawings over its geometry limits.

`native/mermaid` uses [MathRa](https://github.com/matheusmota-dev-br/mathra) 1.12.0 to lay out LaTeX equations.
Trame uses the MIT option for MathRa's code. See [the MIT license](../native/mermaid/licences/mathra-LICENSE-MIT).
MathRa embeds STIX Two Math, copyright 2001–2021 The STIX Fonts Project Authors.
See [the SIL Open Font License 1.1](../native/mermaid/licences/STIXTwoMath-OFL.txt).
Trame uses the MIT option for [roxmltree 0.20.0](../native/mermaid/licences/roxmltree-LICENSE-MIT)
and [ttf-parser 0.25.1](../native/mermaid/licences/ttf-parser-LICENSE-MIT).
Exact versions and SHA-256 are in `native/mermaid/Cargo.lock`.

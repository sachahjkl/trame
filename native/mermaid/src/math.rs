use std::fmt::Write;
use std::panic::catch_unwind;

use mathra::font::{glyph_font, Font};
use mathra::layout::{self, Item, Style};
use mathra::{input::latex, rules::Registry, Options};

use crate::{bytes, TRAME_MERMAID_ERROR, TRAME_MERMAID_OK, TRAME_MERMAID_PANIC};

const MAX_SOURCE_BYTES: usize = 4096;
const MAX_ITEMS: usize = 2048;
const MAX_SVG_BYTES: usize = 1024 * 1024;
const MAX_EM: f32 = 512.0;
const TOO_COMPLEX: &str = "the equation is too complex";
const NO_INK: &str = "the equation has no visible ink";
const BAD_SIZE: &str = "the equation has an invalid or excessive size";

/// Returns SVG on success or an error message on refusal. Release either buffer with `trame_mermaid_free`.
///
/// # Safety
/// `src` points to `src_len` readable bytes (or is null when empty). `out` and `out_len` are writable.
#[no_mangle]
pub unsafe extern "C" fn trame_math_render(
    src: *const u8,
    src_len: usize,
    display: u8,
    out: *mut *mut u8,
    out_len: *mut usize,
) -> i32 {
    if out.is_null() || out_len.is_null() {
        return TRAME_MERMAID_PANIC;
    }
    *out = std::ptr::null_mut();
    *out_len = 0;
    let result = catch_unwind(|| {
        if src_len > MAX_SOURCE_BYTES {
            return Err(format!("the equation exceeds {MAX_SOURCE_BYTES} bytes"));
        }
        let text = std::str::from_utf8(bytes(src, src_len))
            .map_err(|_| "the equation is not UTF-8".to_string())?;
        render(text, display != 0)
    });
    let (code, body) = match result {
        Ok(Ok(svg)) => (TRAME_MERMAID_OK, svg),
        Ok(Err(why)) => (TRAME_MERMAID_ERROR, why),
        Err(_) => return TRAME_MERMAID_PANIC,
    };
    let boxed = body.into_bytes().into_boxed_slice();
    *out_len = boxed.len();
    *out = Box::into_raw(boxed) as *mut u8;
    code
}

fn render(text: &str, display: bool) -> Result<String, String> {
    let options = Options::default();
    let mut registry = Registry::default();
    // Markdown supplies LaTeX. Read it directly so that MathRa cannot switch to MathML.
    let (tree, _) = latex::read_in_document(
        text,
        options.locale,
        &mut registry,
        true,
        options.font,
        &options.labels,
        &options.citations,
    )
    .map_err(|err| err.to_string())?;
    let style = if display {
        Style::display()
    } else {
        Style::text()
    }
    .in_font(options.font);
    let mut context = layout::Context {
        locale: options.locale,
        registry: &mut registry,
        strict: true,
        kerning: options.text_kerning,
        fallbacks: &options.fallback_fonts,
    };
    let math_box =
        layout::compose_list(&tree, style, &mut context).map_err(|err| err.to_string())?;
    let font = style.font();
    let em = font.units_per_em();
    let mut svg = String::new();
    let mut remaining = MAX_ITEMS;
    write_items(&mut svg, &math_box.items, font, &mut remaining, em * MAX_EM)?;
    let (left, bottom, right, top) = math_box.ink(font).ok_or(NO_INK)?;
    let x = left.min(0.0) / em;
    let y = -top.max(math_box.height).max(0.0) / em;
    let width = right.max(math_box.width) / em - x;
    let height = -bottom.min(-math_box.depth).min(0.0) / em - y;
    if ![width, height].into_iter().all(|v| v > 0.0 && v <= MAX_EM) {
        return Err(BAD_SIZE.into());
    }
    // Font outlines point up. SVG points down, with the baseline at y = 0.
    let scale = 1.0 / em;
    let result = format!(
        r#"<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x} {y} {width} {height}"><g transform="scale({scale} -{scale})">{svg}</g></svg>"#
    );
    if result.len() > MAX_SVG_BYTES {
        return Err(TOO_COMPLEX.into());
    }
    Ok(result)
}

fn write_items(
    out: &mut String,
    items: &[Item],
    font: &Font,
    remaining: &mut usize,
    limit: f32,
) -> Result<(), &'static str> {
    let bounded = |coords: &[f32]| {
        coords
            .iter()
            .all(|v| v.abs() <= limit)
            .then_some(())
            .ok_or(BAD_SIZE)
    };
    for item in items {
        *remaining = remaining.checked_sub(1).ok_or(TOO_COMPLEX)?;
        // Only geometry goes into Trame's SVG parser. The caller supplies the ink color.
        match *item {
            Item::Glyph {
                id,
                x,
                y,
                scale,
                flip,
                font: fallback,
                ..
            } => {
                bounded(&[x, y, scale])?;
                let path = glyph_font(fallback, font).outline(id);
                let sx = if flip { -scale } else { scale };
                write!(
                    out,
                    r#"<path transform="translate({x} {y}) scale({sx} {scale})" d="{path}"/>"#
                )
                .unwrap();
            }
            Item::Rule {
                x,
                y,
                width,
                height,
                ..
            } => {
                bounded(&[x, y, width, height])?;
                write!(
                    out,
                    r#"<rect x="{x}" y="{y}" width="{width}" height="{height}"/>"#
                )
                .unwrap();
            }
            Item::Line {
                x1,
                y1,
                x2,
                y2,
                thickness,
                ..
            } => {
                bounded(&[x1, y1, x2, y2, thickness])?;
                write!(out, r##"<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="#000000" stroke-width="{thickness}"/>"##).unwrap();
            }
            Item::Ellipse {
                cx,
                cy,
                rx,
                ry,
                thickness,
                ..
            } => {
                bounded(&[cx, cy, rx, ry, thickness])?;
                write!(out, r##"<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="none" stroke="#000000" stroke-width="{thickness}"/>"##).unwrap();
            }
            Item::Transformed {
                matrix: [a, b, c, d, x, y],
                ref items,
            } => {
                bounded(&[a, b, c, d, x, y])?;
                write!(out, r#"<g transform="matrix({a} {b} {c} {d} {x} {y})">"#).unwrap();
                write_items(out, items, font, remaining, limit)?;
                out.push_str("</g>");
            }
            Item::Group { ref items, .. } => write_items(out, items, font, remaining, limit)?,
        }
        if out.len() > MAX_SVG_BYTES {
            return Err(TOO_COMPLEX);
        }
    }
    Ok(())
}

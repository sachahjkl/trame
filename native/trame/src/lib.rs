//! The toolkit's native library: each part's `trame_*` functions, exported from this one static library (their crates
//! mark them `#[no_mangle] pub extern "C"`: linking the crate in keeps them). The parts: text, mermaid, a11y, webp, pdf, filesearch, jpeg.

#[cfg(feature = "text")]
pub extern crate trame_text;
#[cfg(feature = "mermaid")]
pub extern crate trame_mermaid;
#[cfg(feature = "a11y")]
pub extern crate trame_a11y;
#[cfg(feature = "webp")]
pub extern crate trame_webp;
#[cfg(feature = "pdf")]
pub extern crate trame_pdf;
#[cfg(feature = "filesearch")]
pub extern crate trame_filesearch;
#[cfg(feature = "jpeg")]
pub extern crate trame_jpeg;

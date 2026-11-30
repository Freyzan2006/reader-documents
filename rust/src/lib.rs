//! C ABI over djvu-rs for the app's DjVu viewer.
//!
//! Every entry point is synchronous and must be called from one thread per
//! document at a time; the Dart side owns each document on a worker isolate.
//! No entry point unwinds into Dart: panics become the failure value.

use std::ffi::{CStr, CString, c_char};
use std::panic::{AssertUnwindSafe, catch_unwind};
use std::ptr::null_mut;

use djvu_rs::djvu_render::{RenderOptions, render_pixmap};
use djvu_rs::{DjVuBookmark, DjVuDocument, Pixmap, Rotation};
use serde_json::{Value, json};

/// Decoded layers kept across renders, so scrolling back to a page does not
/// decode its wavelets again. Older pages are dropped first.
const RENDER_CACHE_BYTES: usize = 48 * 1024 * 1024;

pub struct Doc {
    inner: DjVuDocument,
    /// Page index of every page component id, for `#<id>` bookmark URLs.
    page_ids: Vec<String>,
}

fn guard<T>(fallback: T, f: impl FnOnce() -> T) -> T {
    catch_unwind(AssertUnwindSafe(f)).unwrap_or(fallback)
}

/// Opens the DjVu file at `path` (UTF-8). Returns null if it cannot be read
/// or parsed. Free with `rdjvu_close`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_open(path: *const c_char) -> *mut Doc {
    guard(null_mut(), || {
        if path.is_null() {
            return null_mut();
        }
        let path = unsafe { CStr::from_ptr(path) }.to_string_lossy().into_owned();
        let Ok(bytes) = std::fs::read(&path) else {
            return null_mut();
        };
        let Ok(inner) = DjVuDocument::parse(&bytes) else {
            return null_mut();
        };
        if inner.page_count() == 0 {
            return null_mut();
        }
        let page_ids = inner
            .component_directory()
            .unwrap_or_default()
            .into_iter()
            .filter(|entry| entry.kind == 'P')
            .map(|entry| entry.id)
            .collect();
        Box::into_raw(Box::new(Doc { inner, page_ids }))
    })
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_close(doc: *mut Doc) {
    if !doc.is_null() {
        let _ = catch_unwind(AssertUnwindSafe(|| drop(unsafe { Box::from_raw(doc) })));
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_page_count(doc: *const Doc) -> i32 {
    guard(0, || unsafe { &*doc }.inner.page_count() as i32)
}

/// Writes every page's displayed size (after its INFO rotation), in source
/// pixels, as `[w0, h0, w1, h1, ...]` into `out`, which holds `len` values.
/// A page whose header cannot be read gets `0, 0`. Returns the number of
/// pages written.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_page_sizes(doc: *const Doc, out: *mut i32, len: usize) -> i32 {
    guard(0, || {
        let doc = unsafe { &*doc };
        let out = unsafe { std::slice::from_raw_parts_mut(out, len) };
        let count = doc.inner.page_count().min(len / 2);
        for index in 0..count {
            let (w, h) = match doc.inner.page(index) {
                Ok(page) => {
                    let (w, h) = (page.width() as i32, page.height() as i32);
                    match page.rotation() {
                        Rotation::Ccw90 | Rotation::Cw90 => (h, w),
                        _ => (w, h),
                    }
                }
                Err(_) => (0, 0),
            };
            out[index * 2] = w;
            out[index * 2 + 1] = h;
        }
        count as i32
    })
}

/// Renders page `index` (0-based) scaled to `width` displayed pixels,
/// keeping its aspect ratio. Damaged layers are skipped rather than failing
/// the page. Returns null on failure. Free with `rdjvu_pixmap_free`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_render(doc: *const Doc, index: i32, width: i32) -> *mut Pixmap {
    guard(null_mut(), || {
        let doc = unsafe { &*doc };
        let Ok(index) = usize::try_from(index) else {
            return null_mut();
        };
        let Ok(page) = doc.inner.page(index) else {
            return null_mut();
        };
        let mut options = RenderOptions::fit_to_width(page, width.max(1) as u32);
        options.permissive = true;
        let result = render_pixmap(page, &options);
        doc.inner.enforce_cache_budget(RENDER_CACHE_BYTES, &[index]);
        match result {
            Ok(pixmap) => Box::into_raw(Box::new(pixmap)),
            Err(_) => null_mut(),
        }
    })
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_pixmap_width(pixmap: *const Pixmap) -> i32 {
    unsafe { &*pixmap }.width as i32
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_pixmap_height(pixmap: *const Pixmap) -> i32 {
    unsafe { &*pixmap }.height as i32
}

/// RGBA, row-major, `width * height * 4` bytes, alpha always 255.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_pixmap_data(pixmap: *const Pixmap) -> *const u8 {
    unsafe { &*pixmap }.data.as_ptr()
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_pixmap_free(pixmap: *mut Pixmap) {
    if !pixmap.is_null() {
        drop(unsafe { Box::from_raw(pixmap) });
    }
}

/// The NAVM outline as JSON: `[{"title": "...", "page": 1, "children": [...]}]`
/// with 1-based page numbers, or `"page": null` for entries that point
/// outside the document. Free with `rdjvu_string_free`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_outline_json(doc: *const Doc) -> *mut c_char {
    guard(null_mut(), || {
        let doc = unsafe { &*doc };
        let nodes: Vec<Value> = doc
            .inner
            .bookmarks()
            .iter()
            .map(|bookmark| outline_node(doc, bookmark))
            .collect();
        CString::new(Value::Array(nodes).to_string())
            .map(CString::into_raw)
            .unwrap_or(null_mut())
    })
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn rdjvu_string_free(value: *mut c_char) {
    if !value.is_null() {
        drop(unsafe { CString::from_raw(value) });
    }
}

fn outline_node(doc: &Doc, bookmark: &DjVuBookmark) -> Value {
    let page = bookmark_page(&bookmark.url, &doc.page_ids, doc.inner.page_count());
    json!({
        "title": bookmark.title,
        "page": page,
        "children": bookmark
            .children
            .iter()
            .map(|child| outline_node(doc, child))
            .collect::<Vec<_>>(),
    })
}

/// Resolves an internal bookmark URL to a 1-based page number. Accepts the
/// numeric spellings DjVu tools write (`#12`, `#page=12`, `#page_12`,
/// `#page12`) and page component ids (`#p0012.djvu`).
fn bookmark_page(url: &str, page_ids: &[String], page_count: usize) -> Option<usize> {
    let fragment = url.strip_prefix('#')?;
    if let Some(index) = page_ids.iter().position(|id| id == fragment) {
        return Some(index + 1);
    }
    let digits = fragment
        .strip_prefix("page")
        .map(|rest| rest.trim_start_matches(['=', '_']))
        .unwrap_or(fragment)
        .trim();
    let page = digits.parse::<usize>().ok()?;
    (1..=page_count).contains(&page).then_some(page)
}

#[cfg(test)]
mod tests {
    use super::bookmark_page;

    #[test]
    fn resolves_numeric_bookmarks() {
        for url in ["#3", "#page=3", "#page_3", "#page3"] {
            assert_eq!(bookmark_page(url, &[], 10), Some(3), "{url}");
        }
    }

    #[test]
    fn resolves_component_ids() {
        let ids = vec!["p0001.djvu".to_string(), "p0002.djvu".to_string()];
        assert_eq!(bookmark_page("#p0002.djvu", &ids, 2), Some(2));
    }

    #[test]
    fn rejects_external_and_out_of_range_targets() {
        assert_eq!(bookmark_page("https://example.com", &[], 10), None);
        assert_eq!(bookmark_page("#0", &[], 10), None);
        assert_eq!(bookmark_page("#11", &[], 10), None);
        assert_eq!(bookmark_page("#chapter", &[], 10), None);
    }
}

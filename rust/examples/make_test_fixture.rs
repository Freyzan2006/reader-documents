//! Writes the synthetic DjVu used by the Dart tests:
//! `cargo run --example make_test_fixture -- ../test/fixtures/djvu/sample.djvu`
//!
//! Three pages of different sizes (portrait, landscape, portrait) with
//! solid colours, bundled as DJVM with a NAVM outline whose entries use
//! both a page-number URL and a page component id.

use djvu_rs::djvm::merge;
use djvu_rs::djvu_encode::PageEncoder;
use djvu_rs::djvu_mut::DjVuDocumentMut;
use djvu_rs::{DjVuBookmark, DjVuDocument, Pixmap};

fn page(width: u32, height: u32, rgb: [u8; 3]) -> Vec<u8> {
    let mut data = Vec::with_capacity((width * height * 4) as usize);
    for _ in 0..width * height {
        data.extend_from_slice(&[rgb[0], rgb[1], rgb[2], 255]);
    }
    let pixmap = Pixmap { width, height, data };
    PageEncoder::from_pixmap(&pixmap)
        .with_dpi(100)
        .encode()
        .expect("encode page")
}

fn main() {
    let out = std::env::args().nth(1).expect("output path");
    let pages = [
        page(200, 300, [200, 40, 40]),
        page(300, 200, [40, 160, 40]),
        page(200, 300, [40, 40, 200]),
    ];
    let bundled = merge(&pages.iter().map(Vec::as_slice).collect::<Vec<_>>()).expect("merge");

    let ids: Vec<String> = DjVuDocument::parse(&bundled)
        .expect("parse merged")
        .component_directory()
        .expect("DIRM")
        .into_iter()
        .filter(|entry| entry.kind == 'P')
        .map(|entry| entry.id)
        .collect();

    let mut document = DjVuDocumentMut::from_bytes(&bundled).expect("mutable doc");
    let bookmark = |title: &str, url: String, children| DjVuBookmark {
        title: title.into(),
        url,
        children,
    };
    document
        .set_bookmarks(&[
            bookmark(
                "Part one",
                "#1".into(),
                vec![bookmark("Landscape", format!("#{}", ids[1]), vec![])],
            ),
            bookmark("Part two", "#page=3".into(), vec![]),
            bookmark("Elsewhere", "https://example.com".into(), vec![]),
        ])
        .expect("set bookmarks");
    std::fs::write(&out, document.into_bytes()).expect("write fixture");
}

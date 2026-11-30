//! Writes the synthetic DjVu used by the Dart tests:
//! `cargo run --example make_test_fixture -- ../test/fixtures/djvu/sample.djvu`
//!
//! Three pages of different sizes (portrait, landscape, portrait) with
//! solid colours, bundled as DJVM with a NAVM outline whose entries use
//! both a page-number URL and a page component id. Pages 1 and 3 carry a
//! hidden text layer; page 2 has none.

use djvu_rs::djvm::merge;
use djvu_rs::djvu_encode::PageEncoder;
use djvu_rs::djvu_mut::DjVuDocumentMut;
use djvu_rs::text::{Rect, TextLayer, TextZone, TextZoneKind};
use djvu_rs::{DjVuBookmark, DjVuDocument, Pixmap};

fn zone(kind: TextZoneKind, text: &str, rect: (u32, u32, u32, u32), children: Vec<TextZone>) -> TextZone {
    let (x, y, width, height) = rect;
    TextZone { kind, rect: Rect { x, y, width, height }, text: text.into(), children }
}

/// A text layer of lines of `(word, x, y, width)`, every word 20 px tall.
fn text_layer(width: u32, height: u32, lines: &[&[(&str, u32, u32, u32)]]) -> TextLayer {
    let line_zones: Vec<TextZone> = lines
        .iter()
        .map(|words| {
            let text = words.iter().map(|w| w.0).collect::<Vec<_>>().join(" ");
            let (x, y) = (words[0].1, words[0].2);
            let last = words.last().unwrap();
            let words = words
                .iter()
                .map(|&(t, x, y, w)| zone(TextZoneKind::Word, t, (x, y, w, 20), vec![]))
                .collect();
            zone(TextZoneKind::Line, &text, (x, y, last.1 + last.3 - x, 20), words)
        })
        .collect();
    let text = line_zones.iter().map(|l| l.text.clone()).collect::<Vec<_>>().join("\n");
    TextLayer {
        zones: vec![zone(TextZoneKind::Page, &text, (0, 0, width, height), line_zones)],
        text,
    }
}

fn page(width: u32, height: u32, rgb: [u8; 3], text: Option<TextLayer>) -> Vec<u8> {
    let mut data = Vec::with_capacity((width * height * 4) as usize);
    for _ in 0..width * height {
        data.extend_from_slice(&[rgb[0], rgb[1], rgb[2], 255]);
    }
    let pixmap = Pixmap { width, height, data };
    let encoder = PageEncoder::from_pixmap(&pixmap).with_dpi(100);
    match text {
        Some(layer) => encoder.with_text_layer(layer),
        None => encoder,
    }
    .encode()
    .expect("encode page")
}

fn main() {
    let out = std::env::args().nth(1).expect("output path");
    let pages = [
        page(
            200,
            300,
            [200, 40, 40],
            Some(text_layer(
                200,
                300,
                &[
                    &[("Hello", 10, 10, 50), ("DjVu", 70, 10, 40), ("world", 120, 10, 60)],
                    &[("Привет", 10, 50, 70), ("мир", 90, 50, 40)],
                ],
            )),
        ),
        page(300, 200, [40, 160, 40], None),
        page(
            200,
            300,
            [40, 40, 200],
            Some(text_layer(200, 300, &[&[("hello", 10, 10, 50), ("again", 70, 10, 50)]])),
        ),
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

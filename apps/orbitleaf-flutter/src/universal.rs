//! Permissive (MIT) universal document reader for EPUB, DOCX, ODT, XLSX, ODS, PPTX, ODP, CSV, MD, TXT, HTML.
#![forbid(unsafe_code)]
#![deny(
    clippy::unwrap_used,
    clippy::expect_used,
    clippy::panic,
    clippy::unimplemented,
    clippy::todo,
    clippy::unreachable
)]

use std::collections::HashMap;
use std::fs::File;
use std::io::Read;
use std::path::Path;

use quick_xml::Reader;
use quick_xml::events::Event;
use zip::ZipArchive;

use crate::api::FlutterError;

const MAX_READ_BYTES: u64 = 64 * 1024 * 1024;

#[derive(Debug, Clone)]
pub struct UniversalChapter {
    pub title: String,
    pub text: String,
}

#[derive(Debug, Clone)]
pub struct UniversalSheet {
    pub name: String,
    pub rows: Vec<Vec<String>>,
}

#[derive(Debug, Clone)]
pub struct UniversalDocument {
    pub title: String,
    pub format: String,
    pub chapters: Vec<UniversalChapter>,
    pub sheets: Vec<UniversalSheet>,
}

pub fn read_universal_file(path: &str) -> Result<UniversalDocument, FlutterError> {
    let p = Path::new(path);
    let meta = std::fs::metadata(p).map_err(|e| FlutterError::Open(format!("{path}: {e}")))?;
    if meta.len() > MAX_READ_BYTES {
        return Err(FlutterError::Open("file exceeds 64 MiB reader limit".into()));
    }
    let ext = p
        .extension()
        .and_then(|e| e.to_str())
        .unwrap_or("")
        .to_ascii_lowercase();
    let title = p
        .file_name()
        .and_then(|n| n.to_str())
        .unwrap_or("Document")
        .to_string();

    match ext.as_str() {
        "txt" | "md" | "markdown" => {
            let text = std::fs::read_to_string(p)
                .map_err(|e| FlutterError::Open(format!("{path}: {e}")))?;
            Ok(UniversalDocument {
                title: title.clone(),
                format: ext,
                chapters: vec![UniversalChapter { title, text }],
                sheets: Vec::new(),
            })
        }
        "html" | "htm" => {
            let raw = std::fs::read_to_string(p)
                .map_err(|e| FlutterError::Open(format!("{path}: {e}")))?;
            Ok(UniversalDocument {
                title: title.clone(),
                format: ext,
                chapters: vec![UniversalChapter {
                    title,
                    text: strip_xml_text(&raw),
                }],
                sheets: Vec::new(),
            })
        }
        "csv" => {
            let raw = std::fs::read_to_string(p)
                .map_err(|e| FlutterError::Open(format!("{path}: {e}")))?;
            let rows = raw
                .lines()
                .map(|line| line.split(',').map(|c| c.trim().to_string()).collect())
                .collect();
            Ok(UniversalDocument {
                title: title.clone(),
                format: "csv".into(),
                chapters: Vec::new(),
                sheets: vec![UniversalSheet { name: title, rows }],
            })
        }
        "epub" => read_epub(p, title),
        "docx" => read_docx(p, title),
        "pptx" => read_pptx(p, title),
        "xlsx" => read_xlsx(p, title),
        "odt" | "odp" => read_odf_text(p, title, &ext),
        "ods" => read_ods(p, title),
        _ => Err(FlutterError::Open(format!("unsupported format: .{ext}"))),
    }
}

fn open_zip(path: &Path) -> Result<ZipArchive<File>, FlutterError> {
    let f = File::open(path).map_err(|e| FlutterError::Open(e.to_string()))?;
    ZipArchive::new(f).map_err(|e| FlutterError::Open(format!("invalid archive: {e}")))
}

fn read_zip_string(zip: &mut ZipArchive<File>, name: &str) -> Option<String> {
    let mut entry = zip.by_name(name).ok()?;
    let mut out = String::new();
    entry.read_to_string(&mut out).ok()?;
    Some(out)
}

fn read_epub(path: &Path, title: String) -> Result<UniversalDocument, FlutterError> {
    let mut zip = open_zip(path)?;
    let mut names: Vec<String> = (0..zip.len())
        .filter_map(|i| zip.by_index(i).ok().map(|f| f.name().to_string()))
        .filter(|n| {
            let lower = n.to_ascii_lowercase();
            lower.ends_with(".xhtml") || lower.ends_with(".html") || lower.ends_with(".htm")
        })
        .collect();
    names.sort();

    let mut chapters = Vec::new();
    for (idx, name) in names.iter().enumerate() {
        if let Some(html) = read_zip_string(&mut zip, name) {
            let text = strip_xml_text(&html);
            if !text.trim().is_empty() {
                chapters.push(UniversalChapter {
                    title: format!("Section {}", idx.saturating_add(1)),
                    text,
                });
            }
        }
    }
    if chapters.is_empty() {
        chapters.push(UniversalChapter {
            title: title.clone(),
            text: "(Empty EPUB)".into(),
        });
    }
    Ok(UniversalDocument {
        title,
        format: "epub".into(),
        chapters,
        sheets: Vec::new(),
    })
}

fn read_docx(path: &Path, title: String) -> Result<UniversalDocument, FlutterError> {
    let mut zip = open_zip(path)?;
    let xml = read_zip_string(&mut zip, "word/document.xml")
        .ok_or_else(|| FlutterError::Open("missing word/document.xml".into()))?;
    let text = extract_paragraphs(&xml, b"p");
    Ok(UniversalDocument {
        title: title.clone(),
        format: "docx".into(),
        chapters: vec![UniversalChapter { title, text }],
        sheets: Vec::new(),
    })
}

fn read_pptx(path: &Path, title: String) -> Result<UniversalDocument, FlutterError> {
    let mut zip = open_zip(path)?;
    let mut slides: Vec<String> = (0..zip.len())
        .filter_map(|i| zip.by_index(i).ok().map(|f| f.name().to_string()))
        .filter(|n| n.starts_with("ppt/slides/slide") && n.ends_with(".xml"))
        .collect();
    slides.sort();

    let mut chapters = Vec::new();
    for (i, slide) in slides.iter().enumerate() {
        if let Some(xml) = read_zip_string(&mut zip, slide) {
            chapters.push(UniversalChapter {
                title: format!("Slide {}", i.saturating_add(1)),
                text: extract_paragraphs(&xml, b"p"),
            });
        }
    }
    Ok(UniversalDocument {
        title,
        format: "pptx".into(),
        chapters,
        sheets: Vec::new(),
    })
}

fn read_xlsx(path: &Path, title: String) -> Result<UniversalDocument, FlutterError> {
    let mut zip = open_zip(path)?;
    let shared = read_zip_string(&mut zip, "xl/sharedStrings.xml")
        .map(|x| parse_shared_strings(&x))
        .unwrap_or_default();

    let mut sheet_paths: Vec<String> = (0..zip.len())
        .filter_map(|i| zip.by_index(i).ok().map(|f| f.name().to_string()))
        .filter(|n| n.starts_with("xl/worksheets/sheet") && n.ends_with(".xml"))
        .collect();
    sheet_paths.sort();

    let mut sheets = Vec::new();
    for (idx, sp) in sheet_paths.iter().enumerate() {
        if let Some(xml) = read_zip_string(&mut zip, sp) {
            sheets.push(UniversalSheet {
                name: format!("Sheet {}", idx.saturating_add(1)),
                rows: parse_xlsx_sheet(&xml, &shared),
            });
        }
    }
    Ok(UniversalDocument {
        title,
        format: "xlsx".into(),
        chapters: Vec::new(),
        sheets,
    })
}

fn read_odf_text(path: &Path, title: String, ext: &str) -> Result<UniversalDocument, FlutterError> {
    let mut zip = open_zip(path)?;
    let xml = read_zip_string(&mut zip, "content.xml")
        .ok_or_else(|| FlutterError::Open("missing content.xml".into()))?;
    let text = extract_paragraphs(&xml, b"p");
    Ok(UniversalDocument {
        title: title.clone(),
        format: ext.to_string(),
        chapters: vec![UniversalChapter { title, text }],
        sheets: Vec::new(),
    })
}

fn read_ods(path: &Path, title: String) -> Result<UniversalDocument, FlutterError> {
    let mut zip = open_zip(path)?;
    let xml = read_zip_string(&mut zip, "content.xml")
        .ok_or_else(|| FlutterError::Open("missing content.xml".into()))?;
    let mut sheets = Vec::new();
    let mut reader = Reader::from_str(&xml);
    let mut current_sheet: Option<UniversalSheet> = None;
    let mut current_row: Vec<String> = Vec::new();
    let mut in_cell = false;
    let mut cell_buf = String::new();

    loop {
        match reader.read_event() {
            Ok(Event::Start(e)) => match e.local_name().as_ref() {
                b"table" => {
                    let name = e
                        .attributes()
                        .flatten()
                        .find(|a| a.key.local_name().as_ref() == b"name")
                        .and_then(|a| String::from_utf8(a.value.to_vec()).ok())
                        .unwrap_or_else(|| format!("Sheet {}", sheets.len().saturating_add(1)));
                    current_sheet = Some(UniversalSheet {
                        name,
                        rows: Vec::new(),
                    });
                }
                b"table-row" => current_row.clear(),
                b"table-cell" => {
                    in_cell = true;
                    cell_buf.clear();
                }
                _ => {}
            },
            Ok(Event::Text(t)) if in_cell => {
                if let Ok(s) = std::str::from_utf8(t.as_ref()) {
                    cell_buf.push_str(s);
                }
            }
            Ok(Event::End(e)) => match e.local_name().as_ref() {
                b"table-cell" => {
                    in_cell = false;
                    current_row.push(cell_buf.trim().to_string());
                }
                b"table-row" => {
                    if let Some(sheet) = current_sheet.as_mut()
                        && !current_row.is_empty()
                    {
                        sheet.rows.push(current_row.clone());
                    }
                }
                b"table" => {
                    if let Some(sheet) = current_sheet.take() {
                        sheets.push(sheet);
                    }
                }
                _ => {}
            },
            Ok(Event::Eof) | Err(_) => break,
            _ => {}
        }
    }

    Ok(UniversalDocument {
        title,
        format: "ods".into(),
        chapters: Vec::new(),
        sheets,
    })
}

fn parse_shared_strings(xml: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut reader = Reader::from_str(xml);
    let mut in_si = false;
    let mut buf = String::new();
    loop {
        match reader.read_event() {
            Ok(Event::Start(e)) if e.local_name().as_ref() == b"si" => {
                in_si = true;
                buf.clear();
            }
            Ok(Event::Text(t)) if in_si => {
                if let Ok(s) = std::str::from_utf8(t.as_ref()) {
                    buf.push_str(s);
                }
            }
            Ok(Event::End(e)) if e.local_name().as_ref() == b"si" => {
                in_si = false;
                out.push(buf.clone());
            }
            Ok(Event::Eof) | Err(_) => break,
            _ => {}
        }
    }
    out
}

fn parse_xlsx_sheet(xml: &str, shared: &[String]) -> Vec<Vec<String>> {
    let mut rows = Vec::new();
    let mut reader = Reader::from_str(xml);
    let mut current_row: Vec<String> = Vec::new();
    let mut cell_type = String::new();
    let mut in_v = false;
    let mut v_buf = String::new();

    loop {
        match reader.read_event() {
            Ok(Event::Start(e)) => match e.local_name().as_ref() {
                b"row" => current_row.clear(),
                b"c" => {
                    cell_type = e
                        .attributes()
                        .flatten()
                        .find(|a| a.key.local_name().as_ref() == b"t")
                        .and_then(|a| String::from_utf8(a.value.to_vec()).ok())
                        .unwrap_or_default();
                }
                b"v" | b"t" => {
                    in_v = true;
                    v_buf.clear();
                }
                _ => {}
            },
            Ok(Event::Text(t)) if in_v => {
                if let Ok(s) = std::str::from_utf8(t.as_ref()) {
                    v_buf.push_str(s);
                }
            }
            Ok(Event::End(e)) => match e.local_name().as_ref() {
                b"v" | b"t" => {
                    in_v = false;
                    let val = if cell_type == "s" {
                        v_buf
                            .trim()
                            .parse::<usize>()
                            .ok()
                            .and_then(|i| shared.get(i))
                            .cloned()
                            .unwrap_or_default()
                    } else {
                        v_buf.trim().to_string()
                    };
                    current_row.push(val);
                    cell_type.clear();
                }
                b"row" => {
                    if !current_row.is_empty() {
                        rows.push(current_row.clone());
                    }
                }
                _ => {}
            },
            Ok(Event::Eof) | Err(_) => break,
            _ => {}
        }
    }
    rows
}

fn extract_paragraphs(xml: &str, para_tag: &[u8]) -> String {
    let mut out = String::new();
    let mut reader = Reader::from_str(xml);
    let mut current = String::new();
    let mut in_para = false;
    loop {
        match reader.read_event() {
            Ok(Event::Start(e)) if e.local_name().as_ref() == para_tag => {
                in_para = true;
                current.clear();
            }
            Ok(Event::Text(t)) if in_para => {
                if let Ok(s) = std::str::from_utf8(t.as_ref()) {
                    current.push_str(s);
                }
            }
            Ok(Event::End(e)) if e.local_name().as_ref() == para_tag => {
                in_para = false;
                let trimmed = current.trim();
                if !trimmed.is_empty() {
                    if !out.is_empty() {
                        out.push_str("\n\n");
                    }
                    out.push_str(trimmed);
                }
            }
            Ok(Event::Eof) | Err(_) => break,
            _ => {}
        }
    }
    out
}

fn strip_xml_text(xml: &str) -> String {
    let mut out = String::new();
    let mut reader = Reader::from_str(xml);
    let mut skip = false;
    let _entities: HashMap<&str, &str> = HashMap::new();
    loop {
        match reader.read_event() {
            Ok(Event::Start(e)) => {
                let name = e.local_name();
                if name.as_ref() == b"script" || name.as_ref() == b"style" {
                    skip = true;
                }
            }
            Ok(Event::End(e)) => {
                let name = e.local_name();
                if name.as_ref() == b"script" || name.as_ref() == b"style" {
                    skip = false;
                } else if matches!(name.as_ref(), b"p" | b"div" | b"h1" | b"h2" | b"h3" | b"li" | b"br")
                    && !out.ends_with('\n')
                {
                    out.push('\n');
                }
            }
            Ok(Event::Text(t)) if !skip => {
                if let Ok(s) = std::str::from_utf8(t.as_ref()) {
                    let trimmed = s.trim();
                    if !trimmed.is_empty() {
                        if !out.is_empty() && !out.ends_with('\n') {
                            out.push(' ');
                        }
                        out.push_str(trimmed);
                    }
                }
            }
            Ok(Event::Eof) | Err(_) => break,
            _ => {}
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn extract_paragraphs_reads_xml_paragraphs() {
        let xml = "<w:document><w:body><w:p><w:r><w:t>Hello</w:t></w:r></w:p><w:p><w:r><w:t>OrbitLeaf</w:t></w:r></w:p></w:body></w:document>";
        assert_eq!(extract_paragraphs(xml, b"p"), "Hello\n\nOrbitLeaf");
    }

    #[test]
    fn parse_xlsx_resolves_shared_strings() {
        let shared = parse_shared_strings("<sst><si><t>Name</t></si><si><t>Score</t></si></sst>");
        let sheet = parse_xlsx_sheet(
            "<worksheet><sheetData><row><c t=\"s\"><v>0</v></c><c t=\"s\"><v>1</v></c></row><row><c><v>42</v></c></row></sheetData></worksheet>",
            &shared,
        );
        assert_eq!(sheet, vec![vec!["Name", "Score"], vec!["42"]]);
    }
}

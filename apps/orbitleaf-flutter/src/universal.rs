//! Permissive (MIT/Apache-2.0) universal document reader for EPUB, DOCX, ODT,
//! XLSX, ODS, PPTX, ODP, CSV, MD, TXT, and HTML.
#![forbid(unsafe_code)]
#![deny(
    clippy::unwrap_used,
    clippy::expect_used,
    clippy::panic,
    clippy::unimplemented,
    clippy::todo,
    clippy::unreachable
)]

use std::fs::File;
use std::io::Read;
use std::path::Path;

use roxmltree::Document as XmlDoc;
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
        .filter_map(|i| {
            zip.by_index(i)
                .ok()
                .and_then(|f| f.name().ok().map(|s| s.into_owned()))
        })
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
    let text = extract_paragraphs(&xml, "p");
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
        .filter_map(|i| {
            zip.by_index(i)
                .ok()
                .and_then(|f| f.name().ok().map(|s| s.into_owned()))
        })
        .filter(|n| n.starts_with("ppt/slides/slide") && n.ends_with(".xml"))
        .collect();
    slides.sort();

    let mut chapters = Vec::new();
    for (i, slide) in slides.iter().enumerate() {
        if let Some(xml) = read_zip_string(&mut zip, slide) {
            chapters.push(UniversalChapter {
                title: format!("Slide {}", i.saturating_add(1)),
                text: extract_paragraphs(&xml, "p"),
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
        .filter_map(|i| {
            zip.by_index(i)
                .ok()
                .and_then(|f| f.name().ok().map(|s| s.into_owned()))
        })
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
    let text = extract_paragraphs(&xml, "p");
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
    let Ok(doc) = XmlDoc::parse(&xml) else {
        return Err(FlutterError::Open("invalid ODS content.xml".into()));
    };
    let mut sheets = Vec::new();
    for table in doc
        .descendants()
        .filter(|n| n.is_element() && n.tag_name().name() == "table")
    {
        let name = table
            .attribute("name")
            .map(str::to_string)
            .unwrap_or_else(|| format!("Sheet {}", sheets.len().saturating_add(1)));
        let mut rows = Vec::new();
        for row_node in table
            .children()
            .filter(|n| n.is_element() && n.tag_name().name() == "table-row")
        {
            let mut row = Vec::new();
            for cell in row_node
                .children()
                .filter(|n| n.is_element() && n.tag_name().name() == "table-cell")
            {
                let text: String = cell
                    .descendants()
                    .filter(|n| n.is_text())
                    .filter_map(|n| n.text())
                    .collect::<Vec<_>>()
                    .join(" ");
                row.push(text.trim().to_string());
            }
            if row.iter().any(|c| !c.is_empty()) {
                rows.push(row);
            }
        }
        sheets.push(UniversalSheet { name, rows });
    }
    Ok(UniversalDocument {
        title,
        format: "ods".into(),
        chapters: Vec::new(),
        sheets,
    })
}

fn parse_shared_strings(xml: &str) -> Vec<String> {
    let Ok(doc) = XmlDoc::parse(xml) else {
        return Vec::new();
    };
    doc.descendants()
        .filter(|n| n.is_element() && n.tag_name().name() == "si")
        .map(|si| {
            si.descendants()
                .filter(|n| n.is_text())
                .filter_map(|n| n.text())
                .collect::<String>()
        })
        .collect()
}

fn parse_xlsx_sheet(xml: &str, shared: &[String]) -> Vec<Vec<String>> {
    let Ok(doc) = XmlDoc::parse(xml) else {
        return Vec::new();
    };
    let mut rows = Vec::new();
    for row_node in doc
        .descendants()
        .filter(|n| n.is_element() && n.tag_name().name() == "row")
    {
        let mut row = Vec::new();
        for cell in row_node
            .children()
            .filter(|n| n.is_element() && n.tag_name().name() == "c")
        {
            let is_shared = cell.attribute("t") == Some("s");
            let raw: String = cell
                .descendants()
                .filter(|n| n.is_element() && matches!(n.tag_name().name(), "v" | "t"))
                .filter_map(|n| n.text())
                .collect();
            let val = if is_shared {
                raw.trim()
                    .parse::<usize>()
                    .ok()
                    .and_then(|i| shared.get(i))
                    .cloned()
                    .unwrap_or_default()
            } else {
                raw.trim().to_string()
            };
            row.push(val);
        }
        if !row.is_empty() {
            rows.push(row);
        }
    }
    rows
}

fn extract_paragraphs(xml: &str, para_tag: &str) -> String {
    let Ok(doc) = XmlDoc::parse(xml) else {
        return String::new();
    };
    let mut paras = Vec::new();
    for node in doc
        .descendants()
        .filter(|n| n.is_element() && n.tag_name().name() == para_tag)
    {
        let text: String = node
            .descendants()
            .filter(|n| n.is_text())
            .filter_map(|n| n.text())
            .collect();
        let trimmed = text.trim();
        if !trimmed.is_empty() {
            paras.push(trimmed.to_string());
        }
    }
    paras.join("\n\n")
}

fn strip_xml_text(xml: &str) -> String {
    if let Ok(doc) = XmlDoc::parse(xml) {
        let mut parts = Vec::new();
        for node in doc.descendants().filter(|n| n.is_text()) {
            if let Some(t) = node.text() {
                let parent = node.parent().map(|p| p.tag_name().name()).unwrap_or("");
                if parent != "script" && parent != "style" {
                    let trimmed = t.trim();
                    if !trimmed.is_empty() {
                        parts.push(trimmed);
                    }
                }
            }
        }
        return parts.join(" ");
    }
    xml.to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn extract_paragraphs_reads_xml_paragraphs() {
        let xml = r#"<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body><w:p><w:r><w:t>Hello</w:t></w:r></w:p><w:p><w:r><w:t>OrbitLeaf</w:t></w:r></w:p></w:body></w:document>"#;
        assert_eq!(extract_paragraphs(xml, "p"), "Hello\n\nOrbitLeaf");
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

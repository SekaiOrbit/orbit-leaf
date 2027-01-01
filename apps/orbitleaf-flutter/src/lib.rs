//! OrbitLeaf Flutter bridge: exposes the pure-Rust PDF engine and headless automation
//! tools for Flutter (via `flutter_rust_bridge` codegen on desktop/CI).
//!
//! Step 1: Core session lifecycle, document metadata, outline, page rendering,
//! and generic headless tool execution (`execute`).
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
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};

use orbitleaf_automation::Automation;
use orbitleaf_engine::{DocId, Document};
use orbitleaf_render::{OpenError, PageRenderer, RenderConfig, RenderRequest, RequestKind};
use serde_json::{Value, json};

/// Errors returned across the Flutter FFI boundary.
#[derive(Debug, thiserror::Error)]
pub enum FlutterError {
    #[error("{0}")]
    Command(String),
    #[error("{0}")]
    Open(String),
    #[error("the document is protected by a password")]
    NeedsPassword,
    #[error("the password is incorrect")]
    WrongPassword,
    #[error("{0}")]
    Render(String),
    #[error("no open document with id {0}")]
    NoDocument(u64),
}

/// A page as the viewer lays it out.
#[derive(Debug, Clone)]
pub struct PageInfo {
    pub width: f32,
    pub height: f32,
    pub label: String,
    pub rotation: u16,
}

/// An open document as the viewer's title, tabs, and properties show it.
#[derive(Debug, Clone)]
pub struct DocumentInfo {
    pub id: u64,
    pub name: String,
    pub path: Option<String>,
    pub pages: Vec<PageInfo>,
    pub title: Option<String>,
    pub author: Option<String>,
    pub pdf_version: String,
    pub file_size: u64,
    pub encrypted: bool,
    pub dirty: bool,
    pub undo: Option<String>,
    pub redo: Option<String>,
    pub has_outline: bool,
    pub generation: u64,
}

/// A bookmark, flattened in reading order.
#[derive(Debug, Clone)]
pub struct OutlineEntry {
    pub title: String,
    pub level: u32,
    pub page: Option<u32>,
    pub children: u32,
}

/// Rendered RGBA image pixels.
#[derive(Debug, Clone)]
pub struct RenderedImage {
    pub width: u32,
    pub height: u32,
    pub rgba: Vec<u8>,
}

/// Engine crate version.
pub fn engine_version() -> String {
    env!("CARGO_PKG_VERSION").into()
}

/// Render page 1 of a PDF file to fit within `max_side` pixels for file-list thumbnails.
pub fn file_thumbnail(path: String, max_side: u32) -> Result<RenderedImage, FlutterError> {
    let bytes = std::fs::read(&path).map_err(|e| FlutterError::Open(format!("{path}: {e}")))?;
    let mut r = PageRenderer::new(Arc::new(bytes), RenderConfig::default());
    if r.page_count() == 0 {
        return Err(FlutterError::Open("the file has no pages".into()));
    }
    let probe = r.render(RenderRequest {
        page: 0,
        kind: RequestKind::Pixels,
        tile: None,
        scale: 0.05,
        tag: 0,
        preview: true,
    });
    if let Some(e) = probe.error {
        return Err(FlutterError::Render(e));
    }
    let (w, h) = (probe.width.max(1) as f32 / 0.05, probe.height.max(1) as f32 / 0.05);
    let scale = (max_side.clamp(16, 2048) as f32 / w.max(h)).max(0.01);
    let out = r.render(RenderRequest {
        page: 0,
        kind: RequestKind::Pixels,
        tile: None,
        scale,
        tag: 0,
        preview: true,
    });
    if let Some(e) = out.error {
        return Err(FlutterError::Render(e));
    }
    Ok(RenderedImage {
        width: out.width,
        height: out.height,
        rgba: out.rgba.to_vec(),
    })
}

const RENDERERS_PER_DOC: usize = 2;
type RendererCache = HashMap<u64, (Arc<Vec<u8>>, Vec<PageRenderer>)>;

/// Stateful engine session shared across Flutter UI screens and tabs.
pub struct FlutterSession {
    auto: Mutex<Automation>,
    renderers: Mutex<RendererCache>,
}

impl Default for FlutterSession {
    fn default() -> Self {
        Self::new()
    }
}

impl FlutterSession {
    pub fn new() -> Self {
        Self {
            auto: Mutex::new(Automation::new()),
            renderers: Mutex::new(HashMap::new()),
        }
    }

    fn lock(&self) -> MutexGuard<'_, Automation> {
        self.auto.lock().unwrap_or_else(PoisonError::into_inner)
    }

    fn cache(&self) -> MutexGuard<'_, RendererCache> {
        self.renderers.lock().unwrap_or_else(PoisonError::into_inner)
    }

    fn with_doc<T>(&self, doc: u64, f: impl FnOnce(&Document) -> T) -> Result<T, FlutterError> {
        let a = self.lock();
        let d = a
            .session()
            .get(DocId(doc))
            .ok_or(FlutterError::NoDocument(doc))?;
        Ok(f(d))
    }

    fn take_renderer(&self, doc: u64, bytes: &Arc<Vec<u8>>, config: RenderConfig) -> PageRenderer {
        let mut cache = self.cache();
        match cache.get_mut(&doc) {
            Some((b, idle)) if Arc::ptr_eq(b, bytes) => idle.pop(),
            _ => None,
        }
        .unwrap_or_else(|| PageRenderer::new(bytes.clone(), config))
    }

    fn return_renderer(&self, doc: u64, bytes: &Arc<Vec<u8>>, renderer: PageRenderer) {
        let mut cache = self.cache();
        let entry = cache
            .entry(doc)
            .or_insert_with(|| (bytes.clone(), Vec::new()));
        if !Arc::ptr_eq(&entry.0, bytes) {
            *entry = (bytes.clone(), Vec::new());
        }
        if entry.1.len() < RENDERERS_PER_DOC {
            entry.1.push(renderer);
        }
    }

    /// Open a PDF from an absolute filesystem path.
    pub fn open(&self, path: String, password: Option<String>) -> Result<DocumentInfo, FlutterError> {
        let mut args = json!({ "path": path });
        if let (Some(p), Some(o)) = (password, args.as_object_mut()) {
            o.insert("password".into(), Value::String(p));
        }
        let out = self
            .lock()
            .call("doc_open", &args)
            .map_err(|e| map_open_message(&e.to_string()))?;
        let first = out.into_iter().find_map(|c| match c {
            orbitleaf_automation::Content::Json(v) => Some(v),
            _ => None,
        });
        let id = first
            .as_ref()
            .and_then(|v| v.get("doc"))
            .and_then(Value::as_u64)
            .ok_or_else(|| FlutterError::Open("the document did not open".into()))?;
        self.with_doc(id, doc_info)
    }

    /// Close an open document tab and drop its cached renderers.
    pub fn close(&self, doc: u64, discard_changes: bool) -> Result<(), FlutterError> {
        self.lock()
            .call(
                "doc_close",
                &json!({ "doc": doc, "discard_changes": discard_changes }),
            )
            .map_err(|e| FlutterError::Command(e.to_string()))?;
        self.cache().remove(&doc);
        Ok(())
    }

    /// List all currently open documents.
    pub fn documents(&self) -> Vec<DocumentInfo> {
        let a = self.lock();
        a.session().docs().iter().map(doc_info).collect()
    }

    /// Document `doc`'s bookmarks/table of contents, flattened in reading order.
    pub fn outline(&self, doc: u64) -> Result<Vec<OutlineEntry>, FlutterError> {
        self.with_doc(doc, |d| {
            let mut out = Vec::new();
            flatten_outline(&d.info.outline, 0, &mut out);
            out
        })
    }

    /// Render a single page at `scale` (1.0 = 72 DPI) to RGBA bytes.
    pub fn render_page(
        &self,
        doc: u64,
        page: u32,
        scale: f32,
        preview: bool,
    ) -> Result<RenderedImage, FlutterError> {
        let (bytes, password, page_count) = self.with_doc(doc, |d| {
            (d.bytes.clone(), d.password.clone(), d.info.pages.len())
        })?;
        let index = page as usize;
        if index >= page_count {
            return Err(FlutterError::Render(format!(
                "page {} is out of range ({page_count} pages)",
                index.saturating_add(1)
            )));
        }
        let config = RenderConfig {
            password: password.as_deref().map(Arc::from),
            ..RenderConfig::default().on_screen()
        };
        let mut renderer = self.take_renderer(doc, &bytes, config);
        let out = renderer.render(RenderRequest {
            page: index,
            kind: RequestKind::Pixels,
            tile: None,
            scale: scale.clamp(0.05, 8.0),
            tag: 0,
            preview,
        });
        self.return_renderer(doc, &bytes, renderer);
        if let Some(e) = out.error {
            return Err(FlutterError::Render(e));
        }
        Ok(RenderedImage {
            width: out.width,
            height: out.height,
            rgba: out.rgba.to_vec(),
        })
    }

    /// Execute any headless automation tool (`doc_compress`, `page_rotate`, etc.) by name + JSON args.
    pub fn execute(&self, tool: String, args_json: String) -> Result<String, FlutterError> {
        let args: Value = if args_json.trim().is_empty() {
            json!({})
        } else {
            serde_json::from_str(&args_json)
                .map_err(|e| FlutterError::Command(format!("invalid JSON arguments: {e}")))?
        };
        let out = self
            .lock()
            .call(&tool, &args)
            .map_err(|e| FlutterError::Command(e.to_string()))?;
        let first = out.into_iter().find_map(|c| match c {
            orbitleaf_automation::Content::Json(v) => Some(v),
            _ => None,
        });
        Ok(first.unwrap_or(Value::Null).to_string())
    }
}

fn map_open_message(message: &str) -> FlutterError {
    if message == OpenError::NeedsPassword.to_string() {
        FlutterError::NeedsPassword
    } else if message == OpenError::WrongPassword.to_string() {
        FlutterError::WrongPassword
    } else {
        FlutterError::Open(message.to_string())
    }
}

fn doc_info(d: &Document) -> DocumentInfo {
    let info = &d.info;
    DocumentInfo {
        id: d.id.0,
        name: d.name.clone(),
        path: d.path.clone(),
        pages: info
            .pages
            .iter()
            .map(|p| PageInfo {
                width: p.width,
                height: p.height,
                label: p.label.clone(),
                rotation: p.rotation,
            })
            .collect(),
        title: info.title.clone(),
        author: info.author.clone(),
        pdf_version: info.pdf_version.clone(),
        file_size: info.file_size as u64,
        encrypted: info.encrypted,
        dirty: d.dirty,
        undo: d.can_undo().map(str::to_string),
        redo: d.can_redo().map(str::to_string),
        has_outline: !info.outline.is_empty(),
        generation: d.edit_generation(),
    }
}

const OUTLINE_DEPTH: u32 = 32;

fn flatten_outline(
    items: &[orbitleaf_render::OutlineItem],
    level: u32,
    out: &mut Vec<OutlineEntry>,
) {
    if level > OUTLINE_DEPTH {
        return;
    }
    for item in items {
        out.push(OutlineEntry {
            title: item.title.clone(),
            level,
            page: item.page.and_then(|p| u32::try_from(p).ok()),
            children: u32::try_from(item.children.len()).unwrap_or(u32::MAX),
        });
        flatten_outline(&item.children, level.saturating_add(1), out);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn session_starts_empty_and_reports_version() {
        let session = FlutterSession::new();
        assert!(session.documents().is_empty());
        assert!(!engine_version().is_empty());
    }

    #[test]
    fn closing_missing_doc_returns_error() {
        let session = FlutterSession::new();
        assert!(session.close(999, true).is_err());
    }
}

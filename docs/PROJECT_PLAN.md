# OrbitLeaf — Project Plan, Status & Agent Rules

> **For AI Agents & Contributors:** Read this document before starting work. You **must** update this file whenever you complete a milestone, add/change a feature or format, modify CI workflows, or change dependencies.

---

## 1. Vision — What OrbitLeaf Is Going to Be

**OrbitLeaf** (`com.sekaiorbit.orbitleaf`, `SekaiOrbit/orbit-leaf`) is a fast, lightweight, cross-platform **all-format document reader and lightweight document/PDF toolkit** targeting **Android** (first), **iOS**, **Windows**, **macOS**, and **Linux**.

- **UI:** Single **Flutter** codebase ([apps/orbitleaf-flutter](file:///apps/orbitleaf-flutter)).
- **Core Engine:** Pure-**Rust** workspace ([crates/](file:///crates)) + headless CLI ([apps/orbitleaf-cli](file:///apps/orbitleaf-cli)).
- **Target Formats:**
  - **PDF** (native Rust rendering + lightweight overlays/annotations + tools)
  - **Ebooks & Text:** `epub`, `fb2`, `md`, `txt`, `html`, `cbz`
  - **Microsoft 365:** `docx`, `xlsx`, `pptx`
  - **LibreOffice:** `odt`, `ods`, `odp`
- **Target Tools & UX:**
  - Multi-tab reader with persistent reading progress (page/chapter, %, zoom, bookmarks, recent & starred files)
  - Night / Reading mode, Table of Contents, search
  - Lightweight edits & overlays (annotations, highlights, notes)
  - Document tools: Compress PDF, Organize/Arrange pages, PDF → Image, Image → PDF, Merge, Split

---

## 2. Strict License Policy (NO GPL / NO Copyleft)

OrbitLeaf is dual-licensed under **MIT OR Apache-2.0** and is designed to allow commercial distribution, ads, and subscriptions without copyleft restrictions.

- **Allowed dependencies ONLY:** Permissive open-source licenses (`MIT`, `Apache-2.0`, `BSD-2-Clause`, `BSD-3-Clause`, `ISC`, `Zlib`, `CC0-1.0`, `MPL-2.0` only if unmodified file-level, and `OFL-1.1` for fonts).
- **STRICTLY FORBIDDEN:**
  - **Never** add any **GPL (v2/v3), AGPL, LGPL, SSPL, or any "force open-source" / copyleft** Rust crate, Dart/Flutter package, JS library, or native binary.
  - **Never** copy, port, or paste code from any GPL/AGPL repository.
- **Branding & Attribution:**
  - Never include third-party trademarks (e.g. ArtCraft/PdfCraft marks).
  - Keep `LICENSE-MIT`, `LICENSE-APACHE`, `NOTICE`, and `ATTRIBUTION.md` intact for all shipped open-source components.

---

## 3. What Has Been Done (Completed)

- **Phase 1 — Rebrand, Architecture & CI/CD (Done):**
  - Transferred & rebranded repository to `SekaiOrbit/orbit-leaf` (`com.sekaiorbit.orbitleaf`).
  - Renamed all Rust workspace crates (`pdfcraft-*` → `orbitleaf-*`) and `apps/orbitleaf-cli`.
  - Removed old `egui` desktop/web UI, Kotlin Android UI, ArtCraft trademarks, and unused vendor UI crates.
  - Created Flutter app ([apps/orbitleaf-flutter](file:///apps/orbitleaf-flutter)) with generated `android/`, `ios/`, `linux/`, `macos/`, `windows/` platform folders and safe-zoned OrbitLeaf app icons & full logo.
  - Set up GitHub Actions workflows: `ci.yml` (PR checks), `build-flutter-android.yml` (`arm64` signed APK), `version-bump.yml`, `release.yml`, `generate-flutter-platforms.yml`.
  - Verified `ORBIT_KEYSTORE_*` release signing secrets and produced signed `arm64` release APKs.

- **Phase 2 — Multi-Tab Reader Shell & Progress (Done):**
  - Added `outline(doc)` to `apps/orbitleaf-flutter/src/lib.rs`.
  - Built interactive `PageCanvas` (pinch-to-zoom, pan, vertical multi-page scroll, RGBA `ui.Image` decode/cache, Night Mode color filter).
  - Added `file_picker` integration, Table of Contents drawer, and `SharedPreferences` persistence for recent files, starred items, theme, and per-document reading progress.

- **Phase 3 — Live Rust FFI (`flutter_rust_bridge`) & Android File Intents (Done):**
  - Refactored `apps/orbitleaf-flutter/src/api.rs` (`#[forbid(unsafe_code)]`) with `flutter_rust_bridge = "=2.13.0"` and `build.rs` auto-detection for `frb_generated.rs`.
  - Added `flutter_rust_bridge.yaml` and `flutter_rust_bridge: ^2.13.0` to `pubspec.yaml`.
  - Added Android `ACTION_VIEW` intent filters (`AndroidManifest.xml`) and `MainActivity.kt` `MethodChannel` + `AndroidIntentService` for opening PDFs/ebooks/Office files from external apps.

- **Phase 4 — Core PDF Tools in Flutter (Done):**
  - Built interactive `PdfToolKind` sheets (`lib/ui/tools/pdf_tools_screen.dart`) wired to `EngineBridge.execute(...)` for Compress (`doc_compress`), Organize/Rotate (`page_rotate`), PDF → Image (`export_images`), Image → PDF (`doc_create_from_images`), Merge (`doc_merge`), and Split (`doc_split`).
  - Added lightweight `AnnotationToolbar` (`lib/ui/viewer/annotation_toolbar.dart`) in `ViewerScreen` for Notes (`comment_add`), quick Rotate, and Save (`doc_save`).

- **Phase 5 — All-Format Document Readers (Done, Permissive Licenses Only):**
  - Added pure-Rust `universal.rs` (`zip` + `quick-xml`, MIT) supporting `epub`, `docx`, `odt`, `xlsx`, `ods`, `pptx`, `odp`, `csv`, `md`, `txt`, and `html`.
  - Added `UniversalReader` (`lib/ui/viewer/universal_reader.dart`) with reflowable typography + spreadsheet grid, integrated into the multi-tab `ViewerScreen` and reading-progress persistence.

---

## 4. Planned Phases (Roadmap)
- **Phase 6 — Store & Monetization Readiness:**
  - Optional AdMob / In-App Purchase / Subscription integration, store screenshots, and Play Store release checklist.

---

## 5. When Agents MUST Update This Document

Every AI agent working on this repository **must** update `docs/PROJECT_PLAN.md` before finishing a task whenever any of the following happen:
1. **A phase or feature is completed** → Move it from Section 4 (*Planned*) to Section 3 (*What Has Been Done*) with a brief summary.
2. **A new file format, tool, or dependency is added** → Document it here and verify its license complies with Section 2 (no GPL/AGPL/copyleft).
3. **CI workflows, build targets, or package IDs change** → Update Section 1 / Section 3 to stay accurate.
4. **Plans change** → Update Section 4 so the next agent always has an accurate roadmap.

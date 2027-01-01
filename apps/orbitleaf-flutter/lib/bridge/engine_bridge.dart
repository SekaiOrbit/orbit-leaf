import 'dart:io';
import 'dart:typed_data';

import '../models/document_models.dart';
import 'frb_generated.dart' as frb;

/// Abstraction over the Rust FFI bridge (`RustEngineBridge` in production,
/// and test doubles in widget tests).
abstract class EngineBridge {
  Future<String> engineVersion();
  Future<DocumentInfo> openPath(String path, {String? password});
  Future<DocumentInfo> openBytes(
    String name,
    Uint8List bytes, {
    String? password,
  });
  Future<void> close(int docId);
  Future<List<OutlineEntry>> outline(int docId);
  Future<RenderedImage> renderPage(
    int docId,
    int page, {
    double scale = 1.0,
    bool preview = false,
  });
  Future<UniversalDocument> readUniversal(String path);
  Future<String> execute(String tool, String argsJson);
}

/// Live `flutter_rust_bridge` implementation backed by `liborbitleaf_flutter`.
class RustEngineBridge implements EngineBridge {
  @override
  Future<String> engineVersion() => frb.engineVersion();

  @override
  Future<DocumentInfo> openPath(String path, {String? password}) async {
    final doc = await frb.openDocument(path: path, password: password);
    return _mapDocument(doc);
  }

  @override
  Future<DocumentInfo> openBytes(
    String name,
    Uint8List bytes, {
    String? password,
  }) async {
    final safeName = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final tmp = File(
      '${Directory.systemTemp.path}/orbitleaf_${DateTime.now().microsecondsSinceEpoch}_$safeName',
    );
    await tmp.writeAsBytes(bytes, flush: true);
    return openPath(tmp.path, password: password);
  }

  @override
  Future<void> close(int docId) => frb.closeDocument(
        doc: BigInt.from(docId),
        discardChanges: false,
      );

  @override
  Future<List<OutlineEntry>> outline(int docId) async {
    final entries = await frb.getOutline(doc: BigInt.from(docId));
    return entries
        .map(
          (e) => OutlineEntry(
            title: e.title,
            level: e.level,
            page: e.page,
            children: e.children,
          ),
        )
        .toList();
  }

  @override
  Future<RenderedImage> renderPage(
    int docId,
    int page, {
    double scale = 1.0,
    bool preview = false,
  }) async {
    final img = await frb.renderPage(
      doc: BigInt.from(docId),
      page: page,
      scale: scale,
      preview: preview,
    );
    return RenderedImage(
      width: img.width,
      height: img.height,
      rgba: img.rgba,
    );
  }

  @override
  Future<UniversalDocument> readUniversal(String path) async {
    final doc = await frb.readUniversal(path: path);
    return UniversalDocument(
      title: doc.title,
      format: doc.format,
      chapters: doc.chapters
          .map((c) => UniversalChapter(title: c.title, text: c.text))
          .toList(),
      sheets: doc.sheets
          .map((s) => UniversalSheet(name: s.name, rows: s.rows))
          .toList(),
    );
  }

  @override
  Future<String> execute(String tool, String argsJson) =>
      frb.executeTool(tool: tool, argsJson: argsJson);

  static DocumentInfo _mapDocument(frb.DocumentInfo doc) {
    return DocumentInfo(
      id: doc.id.toInt(),
      name: doc.name,
      path: doc.path,
      pages: doc.pages
          .map(
            (p) => PageInfo(
              width: p.width,
              height: p.height,
              label: p.label,
              rotation: p.rotation,
            ),
          )
          .toList(),
      title: doc.title,
      author: doc.author,
      pdfVersion: doc.pdfVersion,
      fileSize: doc.fileSize.toInt(),
      encrypted: doc.encrypted,
      dirty: doc.dirty,
      undo: doc.undo,
      redo: doc.redo,
      hasOutline: doc.hasOutline,
      generation: doc.generation.toInt(),
      format: doc.path != null
          ? DocumentFormat.fromPath(doc.path!)
          : DocumentFormat.pdf,
    );
  }
}

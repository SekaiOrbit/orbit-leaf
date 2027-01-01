import 'dart:typed_data';

import '../models/document_models.dart';

/// Abstraction over the Rust FFI bridge (`flutter_rust_bridge` in production,
/// `StubEngineBridge` in widget tests before native codegen).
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

/// In-memory stub bridge so the Flutter UI compiles and widget tests run
/// before `flutter_rust_bridge_codegen` is executed.
class StubEngineBridge implements EngineBridge {
  int _nextId = 1;
  final Map<int, DocumentInfo> _docs = {};

  @override
  Future<String> engineVersion() async => '0.18.1-stub';

  @override
  Future<DocumentInfo> openPath(String path, {String? password}) async {
    final name =
        path.split('/').last.isEmpty ? 'document.pdf' : path.split('/').last;
    final id = _nextId++;
    final doc = DocumentInfo(
      id: id,
      name: name,
      path: path,
      hasOutline: true,
      pages: const [
        PageInfo(width: 595, height: 842, label: '1'),
        PageInfo(width: 595, height: 842, label: '2'),
        PageInfo(width: 595, height: 842, label: '3'),
      ],
    );
    _docs[id] = doc;
    return doc;
  }

  @override
  Future<DocumentInfo> openBytes(
    String name,
    Uint8List bytes, {
    String? password,
  }) async {
    final id = _nextId++;
    final doc = DocumentInfo(
      id: id,
      name: name,
      pages: const [PageInfo(width: 595, height: 842, label: '1')],
      fileSize: bytes.length,
    );
    _docs[id] = doc;
    return doc;
  }

  @override
  Future<void> close(int docId) async {
    _docs.remove(docId);
  }

  @override
  Future<List<OutlineEntry>> outline(int docId) async {
    return const [
      OutlineEntry(title: 'Cover', level: 0, page: 0, children: 0),
      OutlineEntry(title: 'Chapter 1', level: 0, page: 1, children: 1),
      OutlineEntry(title: 'Section 1.1', level: 1, page: 2, children: 0),
    ];
  }

  @override
  Future<RenderedImage> renderPage(
    int docId,
    int page, {
    double scale = 1.0,
    bool preview = false,
  }) async {
    const w = 120;
    const h = 170;
    final rgba = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final idx = (y * w + x) * 4;
        final isHeader = y >= 18 && y <= 24 && x >= 16 && x <= w - 16;
        final isLine = y > 36 &&
            y < h - 24 &&
            y % 14 >= 2 &&
            y % 14 <= 4 &&
            x >= 16 &&
            x <= w - 20 - ((page * 13 + y) % 24);
        final v = (isHeader || isLine) ? 48 : 252;
        rgba[idx] = v;
        rgba[idx + 1] = v;
        rgba[idx + 2] = v;
        rgba[idx + 3] = 255;
      }
    }
    return RenderedImage(width: w, height: h, rgba: rgba);
  }

  @override
  Future<UniversalDocument> readUniversal(String path) async {
    final name = path.split('/').last;
    final fmt = DocumentFormat.fromPath(path);
    if (fmt == DocumentFormat.spreadsheet) {
      return UniversalDocument(
        title: name,
        format: fmt.badge,
        sheets: const [
          UniversalSheet(
            name: 'Sheet 1',
            rows: [
              ['Item', 'Status', 'Value'],
              ['OrbitLeaf', 'Ready', '100%'],
            ],
          ),
        ],
      );
    }
    return UniversalDocument(
      title: name,
      format: fmt.badge,
      chapters: [
        UniversalChapter(
          title: '$name — Section 1',
          text: 'Opened $name in OrbitLeaf universal reader.',
        ),
        UniversalChapter(
          title: '$name — Section 2',
          text: 'Supports EPUB, DOCX, ODT, PPTX, ODP, Markdown, and Text.',
        ),
      ],
    );
  }

  @override
  Future<String> execute(String tool, String argsJson) async => '{}';
}

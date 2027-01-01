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
  Future<RenderedImage> renderPage(
    int docId,
    int page, {
    double scale = 1.0,
    bool preview = false,
  });
  Future<String> execute(String tool, String argsJson);
}

/// In-memory stub bridge so the Flutter UI compiles and tests pass before
/// running `flutter_rust_bridge_codegen` on desktop/CI.
class StubEngineBridge implements EngineBridge {
  int _nextId = 1;
  final Map<int, DocumentInfo> _docs = {};

  @override
  Future<String> engineVersion() async => '0.18.1-stub';

  @override
  Future<DocumentInfo> openPath(String path, {String? password}) async {
    final name = path.split('/').last.isEmpty ? 'document.pdf' : path.split('/').last;
    final id = _nextId++;
    final doc = DocumentInfo(
      id: id,
      name: name,
      path: path,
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
  Future<RenderedImage> renderPage(
    int docId,
    int page, {
    double scale = 1.0,
    bool preview = false,
  }) async {
    return RenderedImage(width: 1, height: 1, rgba: Uint8List.fromList([255, 255, 255, 255]));
  }

  @override
  Future<String> execute(String tool, String argsJson) async => '{}';
}

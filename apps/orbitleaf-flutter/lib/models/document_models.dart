import 'dart:typed_data';

/// Bottom navigation tabs in HomeScreen (mirrors HomeTab in HomeScreen.kt).
enum HomeTab {
  home('Home'),
  files('Files'),
  tools('Tools'),
  profile('Profile');

  const HomeTab(this.label);
  final String label;
}

/// Supported document formats in the multi-tab reader.
enum DocumentFormat {
  pdf('PDF'),
  epub('EPUB'),
  word('Word'),
  spreadsheet('Sheet'),
  presentation('Slides'),
  markdown('Markdown'),
  image('Image');

  const DocumentFormat(this.badge);
  final String badge;

  static DocumentFormat fromPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.epub') || lower.endsWith('.fb2')) return epub;
    if (lower.endsWith('.docx') || lower.endsWith('.odt')) return word;
    if (lower.endsWith('.xlsx') ||
        lower.endsWith('.ods') ||
        lower.endsWith('.csv')) {
      return spreadsheet;
    }
    if (lower.endsWith('.pptx') || lower.endsWith('.odp')) return presentation;
    if (lower.endsWith('.md') ||
        lower.endsWith('.txt') ||
        lower.endsWith('.html') ||
        lower.endsWith('.htm')) {
      return markdown;
    }
    if (lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp')) {
      return image;
    }
    return pdf;
  }
}

class UniversalChapter {
  const UniversalChapter({required this.title, required this.text});
  final String title;
  final String text;
}

class UniversalSheet {
  const UniversalSheet({required this.name, required this.rows});
  final String name;
  final List<List<String>> rows;
}

class UniversalDocument {
  const UniversalDocument({
    required this.title,
    required this.format,
    this.chapters = const [],
    this.sheets = const [],
  });
  final String title;
  final String format;
  final List<UniversalChapter> chapters;
  final List<UniversalSheet> sheets;
}

class PageInfo {
  const PageInfo({
    required this.width,
    required this.height,
    required this.label,
    this.rotation = 0,
  });

  final double width;
  final double height;
  final String label;
  final int rotation;
}

class DocumentInfo {
  const DocumentInfo({
    required this.id,
    required this.name,
    this.path,
    required this.pages,
    this.title,
    this.author,
    this.pdfVersion = '1.7',
    this.fileSize = 0,
    this.encrypted = false,
    this.dirty = false,
    this.undo,
    this.redo,
    this.hasOutline = false,
    this.generation = 0,
    this.format = DocumentFormat.pdf,
  });

  final int id;
  final String name;
  final String? path;
  final List<PageInfo> pages;
  final String? title;
  final String? author;
  final String pdfVersion;
  final int fileSize;
  final bool encrypted;
  final bool dirty;
  final String? undo;
  final String? redo;
  final bool hasOutline;
  final int generation;
  final DocumentFormat format;

  int get pageCount => pages.length;
}

class OutlineEntry {
  const OutlineEntry({
    required this.title,
    required this.level,
    this.page,
    this.children = 0,
  });

  final String title;
  final int level;
  final int? page;
  final int children;
}

class RenderedImage {
  const RenderedImage({
    required this.width,
    required this.height,
    required this.rgba,
  });

  final int width;
  final int height;
  final Uint8List rgba;
}

class FileRow {
  const FileRow({
    required this.key,
    required this.name,
    required this.location,
    required this.dateMillis,
    required this.sizeBytes,
    this.starred = false,
    this.format = DocumentFormat.pdf,
    this.progress = 0.0,
  });

  final String key;
  final String name;
  final String location;
  final int dateMillis;
  final int sizeBytes;
  final bool starred;
  final DocumentFormat format;
  final double progress;
}

/// An open document tab with its reading progress.
class OpenTab {
  const OpenTab({
    required this.document,
    this.currentPage = 0,
    this.scrollProgress = 0.0,
    this.zoom = 1.0,
  });

  final DocumentInfo document;
  final int currentPage;
  final double scrollProgress;
  final double zoom;

  double get progressFraction {
    if (document.pageCount <= 1) return scrollProgress.clamp(0.0, 1.0);
    return ((currentPage + 1) / document.pageCount).clamp(0.0, 1.0);
  }

  OpenTab copyWith({
    DocumentInfo? document,
    int? currentPage,
    double? scrollProgress,
    double? zoom,
  }) {
    return OpenTab(
      document: document ?? this.document,
      currentPage: currentPage ?? this.currentPage,
      scrollProgress: scrollProgress ?? this.scrollProgress,
      zoom: zoom ?? this.zoom,
    );
  }
}

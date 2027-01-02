import 'dart:typed_data';

/// Bottom navigation tabs in HomeScreen (mirrors HomeTab in HomeScreen.kt).
enum HomeTab {
  home('Home'),
  hub('Hub'),
  tools('Tools'),
  profile('Profile');

  const HomeTab(this.label);
  final String label;
}

/// Automatic or user-selected category for feeds and web links.
enum FeedCategory {
  feed('Feed'),
  news('News'),
  manga('Manga'),
  novel('Novel'),
  pdf('PDF'),
  wiki('Wiki');

  const FeedCategory(this.label);
  final String label;

  /// Automatically infer category from a URL when the user leaves it empty.
  static FeedCategory detectFromUrl(String rawUrl) {
    final lower = rawUrl.trim().toLowerCase();
    if (lower.endsWith('.pdf') ||
        lower.contains('/pdf/') ||
        lower.contains('arxiv.org')) {
      return FeedCategory.pdf;
    }
    if (lower.contains('wikipedia.org') ||
        lower.contains('wikimedia.org') ||
        lower.contains('fandom.com') ||
        lower.contains('wiki')) {
      return FeedCategory.wiki;
    }
    if (lower.contains('manga') ||
        lower.contains('comic') ||
        lower.contains('webtoon') ||
        lower.contains('peppercarrot') ||
        lower.contains('xkcd') ||
        lower.contains('.cbz')) {
      return FeedCategory.manga;
    }
    if (lower.contains('opds') ||
        lower.contains('gutenberg') ||
        lower.contains('standardebooks') ||
        lower.contains('novel') ||
        lower.contains('epub') ||
        lower.contains('fiction') ||
        lower.contains('story') ||
        lower.contains('book')) {
      return FeedCategory.novel;
    }
    if (lower.contains('news') ||
        lower.contains('nasa.gov') ||
        lower.contains('bbc.') ||
        lower.contains('reuters.') ||
        lower.contains('apnews.')) {
      return FeedCategory.news;
    }
    return FeedCategory.feed;
  }
}

class FeedSource {
  const FeedSource({
    required this.id,
    required this.name,
    required this.author,
    required this.url,
    required this.siteUrl,
    required this.license,
    required this.category,
    this.enabled = false,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String author;
  final String url;
  final String siteUrl;
  final String license;
  final FeedCategory category;
  final bool enabled;
  final bool isCustom;

  FeedSource copyWith({
    bool? enabled,
    FeedCategory? category,
    String? name,
  }) {
    return FeedSource(
      id: id,
      name: name ?? this.name,
      author: author,
      url: url,
      siteUrl: siteUrl,
      license: license,
      category: category ?? this.category,
      enabled: enabled ?? this.enabled,
      isCustom: isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'author': author,
        'url': url,
        'siteUrl': siteUrl,
        'license': license,
        'category': category.name,
        'enabled': enabled,
        'isCustom': isCustom,
      };

  static FeedSource? fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String?;
    final name = json['name'] as String?;
    final url = json['url'] as String?;
    if (id == null || name == null || url == null) return null;
    final catName = json['category'] as String?;
    final cat = FeedCategory.values.firstWhere(
      (c) => c.name == catName,
      orElse: () => FeedCategory.detectFromUrl(url),
    );
    return FeedSource(
      id: id,
      name: name,
      author: (json['author'] as String?) ?? 'User Link',
      url: url,
      siteUrl: (json['siteUrl'] as String?) ?? url,
      license: (json['license'] as String?) ?? 'User Added',
      category: cat,
      enabled: (json['enabled'] as bool?) ?? true,
      isCustom: (json['isCustom'] as bool?) ?? true,
    );
  }
}

class FeedArticle {
  const FeedArticle({
    required this.id,
    required this.sourceName,
    required this.sourceUrl,
    required this.title,
    required this.summary,
    required this.body,
    required this.link,
    this.imageUrl,
    this.publishedAt,
  });

  final String id;
  final String sourceName;
  final String sourceUrl;
  final String title;
  final String summary;
  final String body;
  final String link;
  final String? imageUrl;
  final DateTime? publishedAt;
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

  Map<String, dynamic> toJson() => {
        'key': key,
        'name': name,
        'location': location,
        'dateMillis': dateMillis,
        'sizeBytes': sizeBytes,
        'starred': starred,
        'format': format.name,
        'progress': progress,
      };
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

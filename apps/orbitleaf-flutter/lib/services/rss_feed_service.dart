import 'dart:convert';
import 'dart:io';

import '../models/document_models.dart';

/// Lightweight, permissive RSS 2.0 & Atom feed fetcher and parser.
class RssFeedService {
  static const _maxArticlesPerFeed = 25;
  static const _timeout = Duration(seconds: 12);

  Future<List<FeedArticle>> fetchAll(List<FeedSource> sources) async {
    final results = await Future.wait(sources.map(_fetchOne));
    final all = results.expand((list) => list).toList();
    all.sort((a, b) {
      final ad = a.publishedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bd = b.publishedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bd.compareTo(ad);
    });
    return all;
  }

  Future<List<FeedArticle>> _fetchOne(FeedSource source) async {
    final uri = Uri.tryParse(source.url);
    if (uri == null || !uri.hasScheme) return const [];
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final req = await client.getUrl(uri).timeout(_timeout);
      req.headers.set(HttpHeaders.userAgentHeader, 'OrbitLeaf/0.1');
      final res = await req.close().timeout(_timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) return const [];
      final raw = await res.transform(utf8.decoder).join().timeout(_timeout);
      return parseFeedXml(raw, source);
    } catch (_) {
      return const [];
    } finally {
      client.close(force: true);
    }
  }

  static List<FeedArticle> parseFeedXml(String xml, FeedSource source) {
    final itemPattern = RegExp(
      r'<(item|entry)\b[^>]*>([\s\S]*?)<\/\1>',
      caseSensitive: false,
    );
    final out = <FeedArticle>[];
    for (final match in itemPattern.allMatches(xml)) {
      if (out.length >= _maxArticlesPerFeed) break;
      final block = match.group(2) ?? '';
      final title = _cleanText(_extractTag(block, ['title']) ?? '');
      if (title.isEmpty) continue;

      final link = _extractLink(block) ?? source.siteUrl;
      final rawBody = _extractTag(
            block,
            ['content:encoded', 'content', 'description', 'summary'],
          ) ??
          '';
      final body = _cleanText(rawBody);
      final summary = body.length > 160 ? '${body.substring(0, 160)}...' : body;
      final imageUrl = _extractImageUrl(block, rawBody);
      final dateStr = _extractTag(
        block,
        ['pubDate', 'published', 'updated', 'dc:date'],
      );
      final publishedAt = dateStr != null ? _parseDate(dateStr) : null;

      out.add(
        FeedArticle(
          id: '${source.id}:${link.hashCode}:${title.hashCode}',
          sourceName: source.name,
          sourceUrl: source.siteUrl,
          title: title,
          summary: summary,
          body: body,
          link: link,
          imageUrl: imageUrl,
          publishedAt: publishedAt,
        ),
      );
    }
    return out;
  }

  static String? _extractTag(String block, List<String> tags) {
    for (final tag in tags) {
      final escaped = RegExp.escape(tag);
      final re = RegExp(
        '<$escaped\\b[^>]*>([\\s\\S]*?)<\\/$escaped>',
        caseSensitive: false,
      );
      final m = re.firstMatch(block);
      if (m != null) {
        var val = m.group(1) ?? '';
        val = val.replaceAll(RegExp(r'^<!\[CDATA\[|\]\]>$'), '');
        if (val.trim().isNotEmpty) return val.trim();
      }
    }
    return null;
  }

  static String? _extractLink(String block) {
    final textLink = _extractTag(block, ['link']);
    if (textLink != null && textLink.startsWith('http')) {
      return _decodeEntities(textLink);
    }
    final atomLink = RegExp(
      "<link\\b[^>]*href=[\"']([^\"']+)[\"'][^>]*>",
      caseSensitive: false,
    ).firstMatch(block);
    if (atomLink != null) {
      return _decodeEntities(atomLink.group(1) ?? '');
    }
    return null;
  }

  static String? _extractImageUrl(String block, String rawHtml) {
    final media = RegExp(
      "<(?:media:thumbnail|media:content|enclosure)\\b[^>]*url=[\"']([^\"']+)[\"']",
      caseSensitive: false,
    ).firstMatch(block);
    if (media != null) {
      final u = media.group(1);
      if (u != null && u.startsWith('http')) return _decodeEntities(u);
    }
    final img = RegExp(
      "<img\\b[^>]*src=[\"']([^\"']+)[\"']",
      caseSensitive: false,
    ).firstMatch(rawHtml);
    if (img != null) {
      final u = img.group(1);
      if (u != null && u.startsWith('http')) return _decodeEntities(u);
    }
    return null;
  }

  static DateTime? _parseDate(String raw) {
    final trimmed = raw.trim();
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso;
    try {
      return HttpDate.parse(trimmed);
    } catch (_) {
      return null;
    }
  }

  static String _cleanText(String raw) {
    var text = raw.replaceAll(RegExp(r'^<!\[CDATA\[|\]\]>$'), '');
    text = text.replaceAll(RegExp(r'<[^>]+>'), ' ');
    text = _decodeEntities(text);
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _decodeEntities(String s) {
    return s
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&nbsp;', ' ');
  }
}

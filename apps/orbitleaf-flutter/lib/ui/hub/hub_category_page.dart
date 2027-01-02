import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/document_models.dart';
import '../../services/rss_feed_service.dart';
import '../../state/app_controller.dart';
import '../../theme/pdf_theme.dart';

/// Category view opened from a Hub category card.
/// Uses the story-feed layout only for [FeedCategory.feed] and [FeedCategory.news].
class HubCategoryPage extends StatelessWidget {
  const HubCategoryPage({
    super.key,
    required this.controller,
    required this.category,
  });

  final AppController controller;
  final FeedCategory category;

  @override
  Widget build(BuildContext context) {
    final isRssOrNews =
        category == FeedCategory.feed || category == FeedCategory.news;
    if (isRssOrNews) {
      return _RssNewsCategoryPage(controller: controller, category: category);
    }
    return _SourceListCategoryPage(controller: controller, category: category);
  }
}

class _RssNewsCategoryPage extends StatefulWidget {
  const _RssNewsCategoryPage({
    required this.controller,
    required this.category,
  });

  final AppController controller;
  final FeedCategory category;

  @override
  State<_RssNewsCategoryPage> createState() => _RssNewsCategoryPageState();
}

class _RssNewsCategoryPageState extends State<_RssNewsCategoryPage> {
  final _service = RssFeedService();
  final Set<String> _bookmarked = {};
  List<FeedArticle> _articles = const [];
  bool _loading = true;
  DateTime? _updatedAt;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final sources = widget.controller.enabledFeedSources
        .where((s) => s.category == widget.category)
        .toList();
    final items =
        sources.isEmpty ? const <FeedArticle>[] : await _service.fetchAll(sources);
    if (!mounted) return;
    setState(() {
      _articles = items;
      _loading = false;
      _updatedAt = DateTime.now();
    });
  }

  String _relativeTime(DateTime? dt) {
    if (dt == null) return 'now';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final sources = widget.controller.enabledFeedSources
        .where((s) => s.category == widget.category)
        .toList();

    return Scaffold(
      backgroundColor: c.home,
      appBar: AppBar(
        backgroundColor: c.home,
        foregroundColor: c.text,
        elevation: 0,
        title: Text(
          widget.category.label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 22),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: Icon(Icons.refresh, color: c.icon),
            onPressed: _refresh,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: sources.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 80),
                  Icon(Icons.rss_feed, size: 48, color: c.accent),
                  const SizedBox(height: 12),
                  Text(
                    'No ${widget.category.label} sources enabled',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Enable starter sources or add your own link in Profile → Feed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.textSecondary, fontSize: 13),
                  ),
                ],
              )
            : _loading && _articles.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        '${_articles.length} stories • ${sources.length} sources'
                        '${_updatedAt != null ? ' • Updated ${_relativeTime(_updatedAt)}' : ''}',
                        style: TextStyle(
                          color: c.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (_articles.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: Text(
                            'No stories loaded. Pull down to refresh.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.textSecondary),
                          ),
                        ),
                      for (final article in _articles)
                        _StoryCard(
                          article: article,
                          timeLabel: _relativeTime(article.publishedAt),
                          bookmarked: _bookmarked.contains(article.id),
                          onToggleBookmark: () {
                            setState(() {
                              if (_bookmarked.contains(article.id)) {
                                _bookmarked.remove(article.id);
                              } else {
                                _bookmarked.add(article.id);
                              }
                            });
                          },
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    _ArticleDetailPage(article: article),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
      ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({
    required this.article,
    required this.timeLabel,
    required this.bookmarked,
    required this.onToggleBookmark,
    required this.onTap,
  });

  final FeedArticle article;
  final String timeLabel;
  final bool bookmarked;
  final VoidCallback onToggleBookmark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    return Card(
      color: c.surfaceRaised,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 76,
                  height: 76,
                  color: c.surface,
                  child: article.imageUrl != null
                      ? Image.network(
                          article.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.article_outlined,
                            color: c.textSecondary,
                            size: 28,
                          ),
                        )
                      : Icon(
                          Icons.article_outlined,
                          color: c.textSecondary,
                          size: 28,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${article.sourceName} • $timeLabel',
                      style: TextStyle(
                        color: c.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      article.title,
                      style: TextStyle(
                        color: c.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (article.summary.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        article.summary,
                        style: TextStyle(
                          color: c.textSecondary,
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  bookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: bookmarked ? c.accent : c.textSecondary,
                  size: 20,
                ),
                onPressed: onToggleBookmark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArticleDetailPage extends StatelessWidget {
  const _ArticleDetailPage({required this.article});
  final FeedArticle article;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    return Scaffold(
      backgroundColor: c.home,
      appBar: AppBar(
        backgroundColor: c.home,
        foregroundColor: c.text,
        elevation: 0,
        title: Text(
          article.sourceName,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: 'Copy original link',
            icon: Icon(Icons.link, color: c.icon),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: article.link));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Original link copied')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            article.title,
            style: TextStyle(
              color: c.text,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Source: ${article.sourceName}',
            style: TextStyle(color: c.accent, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          if (article.imageUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                article.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            article.body.isNotEmpty ? article.body : article.summary,
            style: TextStyle(
              color: c.text,
              fontSize: 16,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            article.link,
            style: TextStyle(color: c.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SourceListCategoryPage extends StatelessWidget {
  const _SourceListCategoryPage({
    required this.controller,
    required this.category,
  });

  final AppController controller;
  final FeedCategory category;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final sources = controller.enabledFeedSources
        .where((s) => s.category == category)
        .toList();

    return Scaffold(
      backgroundColor: c.home,
      appBar: AppBar(
        backgroundColor: c.home,
        foregroundColor: c.text,
        elevation: 0,
        title: Text(
          category.label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 22),
        ),
        actions: [
          if (category == FeedCategory.manga ||
              category == FeedCategory.novel ||
              category == FeedCategory.pdf)
            IconButton(
              tooltip: switch (category) {
                FeedCategory.novel => 'Open local EPUB / book',
                FeedCategory.pdf => 'Open local PDF',
                _ => 'Open local comic / PDF',
              },
              icon: Icon(Icons.folder_open, color: c.accent),
              onPressed: controller.pickAndOpenFile,
            ),
        ],
      ),
      body: sources.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No ${category.label} sources enabled yet.\nEnable them or add a link in Profile → Feed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.textSecondary, fontSize: 14),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: sources.length,
              itemBuilder: (context, index) {
                final s = sources[index];
                return Card(
                  color: c.surfaceRaised,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    title: Text(s.name, style: TextStyle(color: c.text)),
                    subtitle: Text(
                      '${s.author} • ${s.license}\n${s.url}',
                      style: TextStyle(color: c.textSecondary, fontSize: 12),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'Copy link',
                      icon: Icon(Icons.link, color: c.accent),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: s.url));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Link copied')),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
}

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/document_models.dart';
import '../theme/pdf_theme.dart';

/// Persists recent files, per-document reading progress, and user preferences.
class ReadingProgressStore {
  static const _recentKey = 'orbitleaf.recent_files.v1';
  static const _progressPrefix = 'orbitleaf.progress.v1.';
  static const _themeKey = 'orbitleaf.theme.v1';
  static const _usernameKey = 'orbitleaf.profile.username.v1';
  static const _avatarKey = 'orbitleaf.profile.avatar.v1';
  static const _enabledFeedsKey = 'orbitleaf.feeds.enabled.v1';
  static const _enabledCategoriesKey = 'orbitleaf.feeds.categories.v1';
  static const _customFeedsKey = 'orbitleaf.feeds.custom.v1';
  static const _webdavKey = 'orbitleaf.sync.webdav.v1';
  static const _maxRecent = 30;

  Future<ThemeChoice> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_themeKey);
    return ThemeChoice.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => ThemeChoice.system,
    );
  }

  Future<void> saveTheme(ThemeChoice choice) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, choice.name);
  }

  Future<({String username, String? avatarPath})> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_usernameKey);
    final avatar = prefs.getString(_avatarKey);
    return (
      username: (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : 'OrbitLeaf Reader',
      avatarPath: (avatar != null && avatar.isNotEmpty) ? avatar : null,
    );
  }

  Future<void> saveProfile({
    required String username,
    String? avatarPath,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usernameKey, username.trim());
    if (avatarPath == null || avatarPath.isEmpty) {
      await prefs.remove(_avatarKey);
    } else {
      await prefs.setString(_avatarKey, avatarPath);
    }
  }

  Future<Set<String>> loadEnabledFeeds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_enabledFeedsKey) ?? const []).toSet();
  }

  Future<void> saveEnabledFeeds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_enabledFeedsKey, ids.toList());
  }

  Future<Set<FeedCategory>> loadEnabledCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_enabledCategoriesKey) ?? const [];
    return raw
        .map(
          (name) => FeedCategory.values
              .where((c) => c.name == name)
              .cast<FeedCategory?>()
              .firstWhere((_) => true, orElse: () => null),
        )
        .whereType<FeedCategory>()
        .toSet();
  }

  Future<void> saveEnabledCategories(Set<FeedCategory> categories) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _enabledCategoriesKey,
      categories.map((c) => c.name).toList(),
    );
  }

  Future<List<FeedSource>> loadCustomFeeds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customFeedsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(FeedSource.fromJson)
          .whereType<FeedSource>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCustomFeeds(List<FeedSource> feeds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _customFeedsKey,
      jsonEncode(feeds.map((f) => f.toJson()).toList()),
    );
  }

  Future<({String url, String username, String password, String folder, int? lastSyncMillis})?>
      loadWebDavConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_webdavKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final url = map['url'] as String?;
      final username = map['username'] as String?;
      final password = map['password'] as String?;
      if (url == null || username == null || password == null) return null;
      return (
        url: url,
        username: username,
        password: password,
        folder: (map['folder'] as String?) ?? '/OrbitLeaf',
        lastSyncMillis: (map['lastSyncMillis'] as num?)?.toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveWebDavConfig({
    required String url,
    required String username,
    required String password,
    required String folder,
    int? lastSyncMillis,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _webdavKey,
      jsonEncode({
        'url': url,
        'username': username,
        'password': password,
        'folder': folder,
        'lastSyncMillis': lastSyncMillis,
      }),
    );
  }

  Future<void> clearWebDavConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_webdavKey);
  }

  Future<({int page, double scrollProgress, double zoom})?> loadProgress(
    String path,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_progressPrefix$path');
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return (
        page: (map['page'] as num?)?.toInt() ?? 0,
        scrollProgress: (map['scroll'] as num?)?.toDouble() ?? 0.0,
        zoom: (map['zoom'] as num?)?.toDouble() ?? 1.0,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProgress(
    String path, {
    required int page,
    required double scrollProgress,
    required double zoom,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_progressPrefix$path',
      jsonEncode({
        'page': page,
        'scroll': scrollProgress,
        'zoom': zoom,
      }),
    );
  }

  Future<List<FileRow>> loadRecentFiles() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_recentKey);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.whereType<Map<String, dynamic>>().map((m) {
        final fmtName = m['format'] as String?;
        final format = DocumentFormat.values.firstWhere(
          (f) => f.name == fmtName,
          orElse: () => DocumentFormat.pdf,
        );
        return FileRow(
          key: m['key'] as String? ?? '',
          name: m['name'] as String? ?? 'Document',
          location: m['location'] as String? ?? '',
          dateMillis: (m['date'] as num?)?.toInt() ?? 0,
          sizeBytes: (m['size'] as num?)?.toInt() ?? 0,
          starred: m['starred'] as bool? ?? false,
          format: format,
          progress: (m['progress'] as num?)?.toDouble() ?? 0.0,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<FileRow>> upsertRecent(FileRow entry) async {
    final current = await loadRecentFiles();
    final updated = [
      entry,
      ...current.where((item) => item.key != entry.key),
    ].take(_maxRecent).toList();
    await _writeRecent(updated);
    return updated;
  }

  Future<List<FileRow>> toggleStar(String key) async {
    final current = await loadRecentFiles();
    final updated = current
        .map(
          (f) => f.key == key
              ? FileRow(
                  key: f.key,
                  name: f.name,
                  location: f.location,
                  dateMillis: f.dateMillis,
                  sizeBytes: f.sizeBytes,
                  starred: !f.starred,
                  format: f.format,
                  progress: f.progress,
                )
              : f,
        )
        .toList();
    await _writeRecent(updated);
    return updated;
  }

  Future<void> _writeRecent(List<FileRow> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _recentKey,
      jsonEncode(
        list
            .map(
              (f) => {
                'key': f.key,
                'name': f.name,
                'location': f.location,
                'date': f.dateMillis,
                'size': f.sizeBytes,
                'starred': f.starred,
                'format': f.format.name,
                'progress': f.progress,
              },
            )
            .toList(),
      ),
    );
  }
}

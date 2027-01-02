import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../bridge/engine_bridge.dart';
import '../models/document_models.dart';
import '../services/reading_progress_store.dart';
import '../services/webdav_sync_service.dart';
import '../theme/pdf_theme.dart';

/// Top-level application state (mirrors AppViewModel.kt + multi-tab reader state).
class AppController extends ChangeNotifier {
  AppController({
    EngineBridge? bridge,
    ReadingProgressStore? store,
  })  : _bridge = bridge ?? RustEngineBridge(),
        _store = store ?? ReadingProgressStore() {
    unawaited(_init());
  }

  final EngineBridge _bridge;
  final ReadingProgressStore _store;

  ThemeChoice _themeChoice = ThemeChoice.system;
  HomeTab _homeTab = HomeTab.home;
  final List<OpenTab> _tabs = [];
  int _activeTabIndex = -1;
  bool _inViewer = false;
  bool _nightMode = false;
  String? _statusMessage;
  List<FileRow> _recentFiles = const [];
  List<OutlineEntry> _activeOutline = const [];
  final Map<int, UniversalDocument> _universalDocs = {};
  String _username = 'OrbitLeaf Reader';
  String? _avatarPath;
  Set<String> _enabledFeedIds = {};
  Set<FeedCategory> _enabledCategories = {};
  List<FeedSource> _customFeeds = [];
  ({String url, String username, String password, String folder, int? lastSyncMillis})?
      _webdavConfig;

  static const List<FeedSource> defaultFeedSources = [
    FeedSource(
      id: 'builtin.gutenberg',
      name: 'Project Gutenberg',
      author: 'Project Gutenberg',
      url: 'https://www.gutenberg.org/ebooks.opds/',
      siteUrl: 'https://www.gutenberg.org/',
      license: 'Public Domain',
      category: FeedCategory.novel,
    ),
    FeedSource(
      id: 'builtin.standardebooks',
      name: 'Standard Ebooks',
      author: 'Standard Ebooks',
      url: 'https://standardebooks.org/feeds/opds',
      siteUrl: 'https://standardebooks.org/',
      license: 'CC0-1.0 / Public Domain',
      category: FeedCategory.novel,
    ),
    FeedSource(
      id: 'builtin.archive_texts',
      name: 'Internet Archive Texts',
      author: 'Internet Archive',
      url: 'https://archive.org/services/collection-rss.php?collection=texts',
      siteUrl: 'https://archive.org/',
      license: 'Public Domain / Open',
      category: FeedCategory.novel,
    ),
    FeedSource(
      id: 'builtin.feedbooks_pd',
      name: 'Feedbooks Public Domain',
      author: 'Feedbooks',
      url: 'https://www.feedbooks.com/publicdomain/catalog.atom',
      siteUrl: 'https://www.feedbooks.com/publicdomain',
      license: 'Public Domain',
      category: FeedCategory.novel,
    ),
    FeedSource(
      id: 'builtin.wikipedia',
      name: 'Wikipedia Featured',
      author: 'Wikimedia Contributors',
      url: 'https://en.wikipedia.org/w/api.php?action=featuredfeed&feed=featured&feedformat=atom',
      siteUrl: 'https://en.wikipedia.org/',
      license: 'CC BY-SA 4.0',
      category: FeedCategory.wiki,
    ),
    FeedSource(
      id: 'builtin.wikibooks',
      name: 'Wikibooks',
      author: 'Wikimedia Contributors',
      url: 'https://en.wikibooks.org/w/api.php?action=featuredfeed&feed=featured&feedformat=atom',
      siteUrl: 'https://en.wikibooks.org/',
      license: 'CC BY-SA 4.0',
      category: FeedCategory.wiki,
    ),
    FeedSource(
      id: 'builtin.archwiki',
      name: 'ArchWiki',
      author: 'Arch Linux Contributors',
      url: 'https://wiki.archlinux.org/index.php?title=Special:RecentChanges&feed=atom',
      siteUrl: 'https://wiki.archlinux.org/',
      license: 'Open Wiki / Official',
      category: FeedCategory.wiki,
    ),
    FeedSource(
      id: 'builtin.nasa',
      name: 'NASA Breaking News',
      author: 'NASA',
      url: 'https://www.nasa.gov/news-release/feed/',
      siteUrl: 'https://www.nasa.gov/',
      license: 'Public Domain (US Gov)',
      category: FeedCategory.news,
    ),
    FeedSource(
      id: 'builtin.noaa',
      name: 'NOAA News',
      author: 'NOAA',
      url: 'https://www.noaa.gov/news-releases/feed',
      siteUrl: 'https://www.noaa.gov/',
      license: 'Public Domain (US Gov)',
      category: FeedCategory.news,
    ),
    FeedSource(
      id: 'builtin.un_news',
      name: 'UN News',
      author: 'United Nations',
      url: 'https://news.un.org/feed/subscribe/en/news/all/rss.xml',
      siteUrl: 'https://news.un.org/',
      license: 'Public / Official RSS',
      category: FeedCategory.news,
    ),
    FeedSource(
      id: 'builtin.rust_blog',
      name: 'Rust Blog',
      author: 'The Rust Project',
      url: 'https://blog.rust-lang.org/feed.xml',
      siteUrl: 'https://blog.rust-lang.org/',
      license: 'MIT / Apache-2.0',
      category: FeedCategory.feed,
    ),
    FeedSource(
      id: 'builtin.flutter_blog',
      name: 'Flutter Blog',
      author: 'Flutter Team',
      url: 'https://medium.com/feed/flutter',
      siteUrl: 'https://blog.flutter.dev/',
      license: 'BSD-3-Clause / Official',
      category: FeedCategory.feed,
    ),
    FeedSource(
      id: 'builtin.peppercarrot',
      name: 'Pepper&Carrot',
      author: 'David Revoy',
      url: 'https://www.peppercarrot.com/en/rss',
      siteUrl: 'https://www.peppercarrot.com/',
      license: 'CC BY 4.0',
      category: FeedCategory.manga,
    ),
    FeedSource(
      id: 'builtin.xkcd',
      name: 'xkcd',
      author: 'Randall Munroe',
      url: 'https://xkcd.com/atom.xml',
      siteUrl: 'https://xkcd.com/',
      license: 'CC BY-NC 2.5',
      category: FeedCategory.manga,
    ),
    FeedSource(
      id: 'builtin.archive_comics',
      name: 'Internet Archive Comics',
      author: 'Internet Archive',
      url: 'https://archive.org/services/collection-rss.php?collection=comics',
      siteUrl: 'https://archive.org/details/comics',
      license: 'Public Domain / Open',
      category: FeedCategory.manga,
    ),
    FeedSource(
      id: 'builtin.arxiv_ai',
      name: 'arXiv CS.AI Papers',
      author: 'Cornell University / Authors',
      url: 'https://rss.arxiv.org/rss/cs.AI',
      siteUrl: 'https://arxiv.org/',
      license: 'Open Access',
      category: FeedCategory.pdf,
    ),
    FeedSource(
      id: 'builtin.arxiv_physics',
      name: 'arXiv Physics',
      author: 'Cornell University / Authors',
      url: 'https://rss.arxiv.org/rss/physics',
      siteUrl: 'https://arxiv.org/',
      license: 'Open Access',
      category: FeedCategory.pdf,
    ),
    FeedSource(
      id: 'builtin.doaj',
      name: 'DOAJ Open Access',
      author: 'DOAJ',
      url: 'https://doaj.org/feed',
      siteUrl: 'https://doaj.org/',
      license: 'Open Access (CC)',
      category: FeedCategory.pdf,
    ),
  ];

  EngineBridge get bridge => _bridge;
  UniversalDocument? get activeUniversal =>
      activeTab != null ? _universalDocs[activeTab!.document.id] : null;
  ThemeChoice get themeChoice => _themeChoice;
  HomeTab get homeTab => _homeTab;
  List<OpenTab> get tabs => List.unmodifiable(_tabs);
  int get activeTabIndex => _activeTabIndex;
  OpenTab? get activeTab =>
      (_activeTabIndex >= 0 && _activeTabIndex < _tabs.length)
          ? _tabs[_activeTabIndex]
          : null;
  bool get inViewer => _inViewer && activeTab != null;
  bool get nightMode => _nightMode;
  String? get statusMessage => _statusMessage;
  List<FileRow> get recentFiles => _recentFiles;
  List<OutlineEntry> get activeOutline => _activeOutline;
  String get username => _username;
  String? get avatarPath => _avatarPath;

  List<FeedSource> get feedSources => [
        for (final s in defaultFeedSources)
          s.copyWith(enabled: _enabledFeedIds.contains(s.id)),
        ..._customFeeds,
      ];

  List<FeedSource> get enabledFeedSources =>
      feedSources.where((s) => s.enabled).toList();

  Set<FeedCategory> get enabledCategories => Set.unmodifiable(_enabledCategories);

  bool isCategoryEnabled(FeedCategory category) =>
      _enabledCategories.contains(category);

  bool get isWebDavConnected => _webdavConfig != null;
  String? get webDavUsername => _webdavConfig?.username;
  String? get webDavUrl => _webdavConfig?.url;
  String get webDavFolder => _webdavConfig?.folder ?? '/OrbitLeaf';
  int? get webDavLastSyncMillis => _webdavConfig?.lastSyncMillis;

  Future<void> _init() async {
    _themeChoice = await _store.loadTheme();
    _recentFiles = await _store.loadRecentFiles();
    final profile = await _store.loadProfile();
    _username = profile.username;
    _avatarPath = profile.avatarPath;
    _enabledFeedIds = await _store.loadEnabledFeeds();
    _enabledCategories = await _store.loadEnabledCategories();
    _customFeeds = await _store.loadCustomFeeds();
    _webdavConfig = await _store.loadWebDavConfig();
    notifyListeners();
  }

  Future<({bool ok, String message})> loginWebDav({
    required String url,
    required String username,
    required String password,
    required String folder,
  }) async {
    final service = WebDavSyncService();
    final cleanFolder = folder.trim().isEmpty ? '/OrbitLeaf' : folder.trim();
    final res = await service.testAndEnsureFolder(
      serverUrl: url,
      username: username,
      password: password,
      folder: cleanFolder,
    );
    if (res.ok) {
      _webdavConfig = (
        url: url.trim(),
        username: username.trim(),
        password: password,
        folder: cleanFolder,
        lastSyncMillis: _webdavConfig?.lastSyncMillis,
      );
      await _store.saveWebDavConfig(
        url: _webdavConfig!.url,
        username: _webdavConfig!.username,
        password: _webdavConfig!.password,
        folder: _webdavConfig!.folder,
        lastSyncMillis: _webdavConfig!.lastSyncMillis,
      );
      notifyListeners();
    }
    return res;
  }

  Future<({bool ok, String message})> syncWebDavNow() async {
    final cfg = _webdavConfig;
    if (cfg == null) {
      return (ok: false, message: 'Connect a WebDAV account first.');
    }
    final payload = jsonEncode({
      'version': 1,
      'username': _username,
      'theme': _themeChoice.name,
      'enabledCategories': _enabledCategories.map((c) => c.name).toList(),
      'enabledFeeds': _enabledFeedIds.toList(),
      'customFeeds': _customFeeds.map((f) => f.toJson()).toList(),
      'recentFiles': _recentFiles.map((r) => r.toJson()).toList(),
      'syncedAt': DateTime.now().toIso8601String(),
    });
    final res = await WebDavSyncService().uploadSnapshot(
      serverUrl: cfg.url,
      username: cfg.username,
      password: cfg.password,
      folder: cfg.folder,
      jsonPayload: payload,
    );
    if (res.ok) {
      final now = DateTime.now().millisecondsSinceEpoch;
      _webdavConfig = (
        url: cfg.url,
        username: cfg.username,
        password: cfg.password,
        folder: cfg.folder,
        lastSyncMillis: now,
      );
      await _store.saveWebDavConfig(
        url: cfg.url,
        username: cfg.username,
        password: cfg.password,
        folder: cfg.folder,
        lastSyncMillis: now,
      );
      notifyListeners();
    }
    return res;
  }

  Future<void> disconnectWebDav() async {
    _webdavConfig = null;
    await _store.clearWebDavConfig();
    notifyListeners();
  }

  void toggleCategory(FeedCategory category, bool enabled) {
    if (enabled) {
      _enabledCategories.add(category);
    } else {
      _enabledCategories.remove(category);
    }
    unawaited(_store.saveEnabledCategories(_enabledCategories));
    notifyListeners();
  }

  void toggleFeedSource(String id, bool enabled) {
    final customIdx = _customFeeds.indexWhere((f) => f.id == id);
    if (customIdx != -1) {
      _customFeeds[customIdx] = _customFeeds[customIdx].copyWith(enabled: enabled);
      unawaited(_store.saveCustomFeeds(_customFeeds));
    } else {
      if (enabled) {
        _enabledFeedIds.add(id);
      } else {
        _enabledFeedIds.remove(id);
      }
      unawaited(_store.saveEnabledFeeds(_enabledFeedIds));
    }
    notifyListeners();
  }

  void addCustomFeed({
    required String url,
    String? name,
    FeedCategory? category,
  }) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    final normalized =
        trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(normalized);
    final resolvedName = (name != null && name.trim().isNotEmpty)
        ? name.trim()
        : (uri?.host.isNotEmpty == true ? uri!.host : normalized);
    final resolvedCategory = category ?? FeedCategory.detectFromUrl(normalized);
    final feed = FeedSource(
      id: 'custom.${DateTime.now().microsecondsSinceEpoch}',
      name: resolvedName,
      author: 'User Link',
      url: normalized,
      siteUrl: uri != null && uri.hasScheme ? '${uri.scheme}://${uri.host}' : normalized,
      license: 'User Added',
      category: resolvedCategory,
      enabled: true,
      isCustom: true,
    );
    _customFeeds = [..._customFeeds, feed];
    unawaited(_store.saveCustomFeeds(_customFeeds));
    notifyListeners();
  }

  void removeCustomFeed(String id) {
    _customFeeds = _customFeeds.where((f) => f.id != id).toList();
    unawaited(_store.saveCustomFeeds(_customFeeds));
    notifyListeners();
  }

  void setUsername(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed == _username) return;
    _username = trimmed;
    unawaited(_store.saveProfile(username: _username, avatarPath: _avatarPath));
    notifyListeners();
  }

  Future<void> pickAvatar() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.image);
      final path = result?.files.single.path;
      if (path == null || path.isEmpty) return;
      _avatarPath = path;
      await _store.saveProfile(username: _username, avatarPath: _avatarPath);
      notifyListeners();
    } catch (e) {
      _statusMessage = e.toString();
      notifyListeners();
    }
  }

  void clearAvatar() {
    if (_avatarPath == null) return;
    _avatarPath = null;
    unawaited(_store.saveProfile(username: _username, avatarPath: null));
    notifyListeners();
  }

  void setThemeChoice(ThemeChoice choice) {
    if (_themeChoice == choice) return;
    _themeChoice = choice;
    unawaited(_store.saveTheme(choice));
    notifyListeners();
  }

  void toggleNightMode() {
    _nightMode = !_nightMode;
    notifyListeners();
  }

  void selectHomeTab(HomeTab tab) {
    if (_homeTab == tab) return;
    _homeTab = tab;
    notifyListeners();
  }

  Future<void> pickAndOpenFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const [
          'pdf',
          'epub',
          'docx',
          'xlsx',
          'pptx',
          'odt',
          'ods',
          'odp',
          'md',
          'txt',
        ],
      );
      final path = result?.files.single.path;
      if (path != null && path.isNotEmpty) {
        await openPath(path);
      }
    } catch (e) {
      _statusMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> openPath(String path, {String? password}) async {
    final existingIdx = _tabs.indexWhere((t) => t.document.path == path);
    if (existingIdx != -1) {
      _activeTabIndex = existingIdx;
      _inViewer = true;
      await _loadOutlineForActive();
      notifyListeners();
      return;
    }
    try {
      final format = DocumentFormat.fromPath(path);
      late final DocumentInfo doc;
      if (format == DocumentFormat.pdf) {
        doc = await _bridge.openPath(path, password: password);
      } else {
        final uni = await _bridge.readUniversal(path);
        final sectionCount = uni.sheets.isNotEmpty
            ? uni.sheets.length
            : (uni.chapters.isNotEmpty ? uni.chapters.length : 1);
        final docId = DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF;
        _universalDocs[docId] = uni;
        doc = DocumentInfo(
          id: docId,
          name: uni.title,
          path: path,
          format: format,
          pages: List.generate(
            sectionCount,
            (i) => PageInfo(width: 595, height: 842, label: '${i + 1}'),
          ),
        );
      }
      final saved = await _store.loadProgress(path);
      final clampedPage = saved != null && doc.pageCount > 0
          ? saved.page.clamp(0, doc.pageCount - 1)
          : 0;
      final tab = OpenTab(
        document: doc,
        currentPage: clampedPage,
        scrollProgress: saved?.scrollProgress ?? 0.0,
        zoom: saved?.zoom ?? 1.0,
      );
      _tabs.add(tab);
      _activeTabIndex = _tabs.length - 1;
      _inViewer = true;
      _recentFiles = await _store.upsertRecent(
        FileRow(
          key: path,
          name: doc.name,
          location: path,
          dateMillis: DateTime.now().millisecondsSinceEpoch,
          sizeBytes: doc.fileSize,
          format: doc.format,
          progress: tab.progressFraction,
        ),
      );
      await _loadOutlineForActive();
      notifyListeners();
    } catch (e) {
      _statusMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> switchTab(int index) async {
    if (index < 0 || index >= _tabs.length) return;
    _activeTabIndex = index;
    _inViewer = true;
    await _loadOutlineForActive();
    notifyListeners();
  }

  Future<void> _loadOutlineForActive() async {
    final tab = activeTab;
    if (tab == null) {
      _activeOutline = const [];
      return;
    }
    try {
      _activeOutline = await _bridge.outline(tab.document.id);
    } catch (_) {
      _activeOutline = const [];
    }
  }

  void updateProgress({int? page, double? scrollProgress, double? zoom}) {
    final current = activeTab;
    if (current == null) return;
    final updated = current.copyWith(
      currentPage: page ?? current.currentPage,
      scrollProgress: scrollProgress ?? current.scrollProgress,
      zoom: zoom ?? current.zoom,
    );
    _tabs[_activeTabIndex] = updated;
    final path = updated.document.path;
    if (path != null) {
      unawaited(
        _store.saveProgress(
          path,
          page: updated.currentPage,
          scrollProgress: updated.scrollProgress,
          zoom: updated.zoom,
        ),
      );
      unawaited(
        _store
            .upsertRecent(
              FileRow(
                key: path,
                name: updated.document.name,
                location: path,
                dateMillis: DateTime.now().millisecondsSinceEpoch,
                sizeBytes: updated.document.fileSize,
                format: updated.document.format,
                progress: updated.progressFraction,
              ),
            )
            .then((list) {
          _recentFiles = list;
        }),
      );
    }
    notifyListeners();
  }

  Future<void> toggleStar(String key) async {
    _recentFiles = await _store.toggleStar(key);
    notifyListeners();
  }

  Future<void> closeTab(int index) async {
    if (index < 0 || index >= _tabs.length) return;
    final removed = _tabs.removeAt(index);
    if (removed.document.format == DocumentFormat.pdf) {
      await _bridge.close(removed.document.id);
    } else {
      _universalDocs.remove(removed.document.id);
    }
    if (_tabs.isEmpty) {
      _activeTabIndex = -1;
      _inViewer = false;
      _activeOutline = const [];
    } else if (_activeTabIndex >= _tabs.length) {
      _activeTabIndex = _tabs.length - 1;
      await _loadOutlineForActive();
    } else {
      await _loadOutlineForActive();
    }
    notifyListeners();
  }

  void returnHome() {
    _inViewer = false;
    notifyListeners();
  }

  void openViewer() {
    if (_tabs.isNotEmpty) {
      _inViewer = true;
      notifyListeners();
    }
  }

  void clearStatus() {
    _statusMessage = null;
  }
}

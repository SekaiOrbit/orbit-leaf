import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../bridge/engine_bridge.dart';
import '../models/document_models.dart';
import '../services/reading_progress_store.dart';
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

  Future<void> _init() async {
    _themeChoice = await _store.loadTheme();
    _recentFiles = await _store.loadRecentFiles();
    final profile = await _store.loadProfile();
    _username = profile.username;
    _avatarPath = profile.avatarPath;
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

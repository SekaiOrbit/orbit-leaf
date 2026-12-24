import 'package:flutter/foundation.dart';

import '../bridge/engine_bridge.dart';
import '../models/document_models.dart';
import '../theme/pdf_theme.dart';

/// Top-level application state (mirrors AppViewModel.kt + multi-tab reader state).
class AppController extends ChangeNotifier {
  AppController({EngineBridge? bridge})
      : _bridge = bridge ?? StubEngineBridge();

  final EngineBridge _bridge;

  ThemeChoice _themeChoice = ThemeChoice.system;
  HomeTab _homeTab = HomeTab.home;
  final List<OpenTab> _tabs = [];
  int _activeTabIndex = -1;
  bool _inViewer = false;
  String? _statusMessage;

  final List<FileRow> _recentFiles = const [];

  ThemeChoice get themeChoice => _themeChoice;
  HomeTab get homeTab => _homeTab;
  List<OpenTab> get tabs => List.unmodifiable(_tabs);
  int get activeTabIndex => _activeTabIndex;
  OpenTab? get activeTab =>
      (_activeTabIndex >= 0 && _activeTabIndex < _tabs.length)
          ? _tabs[_activeTabIndex]
          : null;
  bool get inViewer => _inViewer && activeTab != null;
  String? get statusMessage => _statusMessage;
  List<FileRow> get recentFiles => _recentFiles;

  void setThemeChoice(ThemeChoice choice) {
    if (_themeChoice == choice) return;
    _themeChoice = choice;
    notifyListeners();
  }

  void selectHomeTab(HomeTab tab) {
    if (_homeTab == tab) return;
    _homeTab = tab;
    notifyListeners();
  }

  Future<void> openPath(String path, {String? password}) async {
    final existingIdx = _tabs.indexWhere((t) => t.document.path == path);
    if (existingIdx != -1) {
      _activeTabIndex = existingIdx;
      _inViewer = true;
      notifyListeners();
      return;
    }
    try {
      final doc = await _bridge.openPath(path, password: password);
      _tabs.add(OpenTab(document: doc));
      _activeTabIndex = _tabs.length - 1;
      _inViewer = true;
      notifyListeners();
    } catch (e) {
      _statusMessage = e.toString();
      notifyListeners();
    }
  }

  void switchTab(int index) {
    if (index < 0 || index >= _tabs.length) return;
    _activeTabIndex = index;
    _inViewer = true;
    notifyListeners();
  }

  void updateProgress({int? page, double? scrollProgress, double? zoom}) {
    final current = activeTab;
    if (current == null) return;
    _tabs[_activeTabIndex] = current.copyWith(
      currentPage: page ?? current.currentPage,
      scrollProgress: scrollProgress ?? current.scrollProgress,
      zoom: zoom ?? current.zoom,
    );
    notifyListeners();
  }

  Future<void> closeTab(int index) async {
    if (index < 0 || index >= _tabs.length) return;
    final removed = _tabs.removeAt(index);
    await _bridge.close(removed.document.id);
    if (_tabs.isEmpty) {
      _activeTabIndex = -1;
      _inViewer = false;
    } else if (_activeTabIndex >= _tabs.length) {
      _activeTabIndex = _tabs.length - 1;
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

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../bridge/engine_bridge.dart';
import '../../models/document_models.dart';
import '../../theme/pdf_theme.dart';

/// Night-mode color inversion matrix for comfortable dark-room PDF reading.
const _nightModeMatrix = ColorFilter.matrix(<double>[
  -1, 0, 0, 0, 255,
  0, -1, 0, 0, 255,
  0, 0, -1, 0, 255,
  0, 0, 0, 1, 0,
]);

/// Interactive multi-page PDF canvas with pinch-zoom, pan, and RGBA page cache.
class PageCanvas extends StatefulWidget {
  const PageCanvas({
    super.key,
    required this.bridge,
    required this.tab,
    required this.nightMode,
    required this.onPageChanged,
    this.scrollController,
  });

  final EngineBridge bridge;
  final OpenTab tab;
  final bool nightMode;
  final ValueChanged<int> onPageChanged;
  final ScrollController? scrollController;

  @override
  State<PageCanvas> createState() => _PageCanvasState();
}

class _PageCanvasState extends State<PageCanvas> {
  final Map<int, ui.Image> _pageImages = {};
  final Set<int> _loading = {};
  late final ScrollController _scrollController;
  bool _ownsController = false;

  @override
  void initState() {
    super.initState();
    if (widget.scrollController != null) {
      _scrollController = widget.scrollController!;
    } else {
      _scrollController = ScrollController();
      _ownsController = true;
    }
    _scrollController.addListener(_onScroll);
    _prefetchAround(widget.tab.currentPage);
  }

  @override
  void didUpdateWidget(covariant PageCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab.document.id != widget.tab.document.id ||
        oldWidget.tab.document.generation != widget.tab.document.generation) {
      _disposeImages();
      _prefetchAround(widget.tab.currentPage);
    } else if (oldWidget.tab.currentPage != widget.tab.currentPage) {
      _prefetchAround(widget.tab.currentPage);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    if (_ownsController) {
      _scrollController.dispose();
    }
    _disposeImages();
    super.dispose();
  }

  void _disposeImages() {
    for (final img in _pageImages.values) {
      img.dispose();
    }
    _pageImages.clear();
    _loading.clear();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final doc = widget.tab.document;
    if (doc.pageCount <= 1) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    if (maxExtent <= 0) return;
    final fraction = (_scrollController.offset / maxExtent).clamp(0.0, 1.0);
    final estimatedPage = (fraction * (doc.pageCount - 1)).round();
    if (estimatedPage != widget.tab.currentPage) {
      widget.onPageChanged(estimatedPage);
    }
  }

  void _prefetchAround(int centerPage) {
    final total = widget.tab.document.pageCount;
    for (var p = centerPage - 1; p <= centerPage + 2; p++) {
      if (p >= 0 && p < total) {
        unawaited(_loadPage(p));
      }
    }
  }

  Future<void> _loadPage(int page) async {
    if (_pageImages.containsKey(page) || _loading.contains(page)) return;
    _loading.add(page);
    try {
      final rendered = await widget.bridge.renderPage(
        widget.tab.document.id,
        page,
        scale: 1.5,
      );
      if (!mounted) return;
      final completer = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        rendered.rgba,
        rendered.width,
        rendered.height,
        ui.PixelFormat.rgba8888,
        completer.complete,
      );
      final img = await completer.future;
      if (!mounted) {
        img.dispose();
        return;
      }
      setState(() {
        _pageImages[page] = img;
      });
    } catch (_) {
      // Keep placeholder on transient render error.
    } finally {
      _loading.remove(page);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final doc = widget.tab.document;

    return InteractiveViewer(
      minScale: 0.75,
      maxScale: 4.0,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        itemCount: doc.pageCount,
        itemBuilder: (context, index) {
          final page = doc.pages[index];
          final aspect = page.height > 0 ? page.width / page.height : 0.707;
          final image = _pageImages[index];
          if (image == null) {
            unawaited(_loadPage(index));
          }

          Widget pageBody;
          if (image != null) {
            final raw = RawImage(image: image, fit: BoxFit.contain);
            pageBody = widget.nightMode
                ? ColorFiltered(colorFilter: _nightModeMatrix, child: raw)
                : raw;
          } else {
            pageBody = Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: c.accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Page ${page.label}',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: AspectRatio(
              aspectRatio: aspect,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.nightMode ? const Color(0xFF121212) : Colors.white,
                  border: Border.all(color: c.pageEdge),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: pageBody,
              ),
            ),
          );
        },
      ),
    );
  }
}

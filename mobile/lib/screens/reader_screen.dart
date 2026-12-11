import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/book_store.dart';

/// Secret unlock: on page >= 10, tap corners within 10s:
/// top-right → bottom-left → top-left → bottom-right (100x100 each).
class ReaderScreen extends StatefulWidget {
  final BookItem book;

  const ReaderScreen({super.key, required this.book});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  static const _corner = 100.0;
  static const _expected = ['tr', 'bl', 'tl', 'br'];

  List<String> _pages = const [];
  int _pageIndex = 0;
  bool _loading = true;
  final List<String> _gesture = [];
  Timer? _gestureTimer;
  Offset? _flashCorner;
  Timer? _flashTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _gestureTimer?.cancel();
    _flashTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final pages = await context.read<AppState>().books.paginate(widget.book);
    if (!mounted) return;
    setState(() {
      _pages = pages;
      _loading = false;
    });
  }

  void _flash(Offset local, Size size) {
    setState(() => _flashCorner = local);
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted) setState(() => _flashCorner = null);
    });
  }

  String? _hitCorner(Offset local, Size size) {
    final x = local.dx;
    final y = local.dy;
    if (x >= size.width - _corner && y <= _corner) return 'tr';
    if (x <= _corner && y >= size.height - _corner) return 'bl';
    if (x <= _corner && y <= _corner) return 'tl';
    if (x >= size.width - _corner && y >= size.height - _corner) return 'br';
    return null;
  }

  void _onTapDown(TapDownDetails details, Size size) {
    final corner = _hitCorner(details.localPosition, size);
    if (corner == null) return;
    _flash(details.localPosition, size);

    // Only accept unlock sequence from page 10 onward (1-based page 10 => index 9).
    if (_pageIndex < 9) {
      _resetGesture();
      return;
    }

    if (_gesture.isEmpty) {
      _gestureTimer?.cancel();
      _gestureTimer = Timer(const Duration(seconds: 10), _resetGesture);
    }

    final next = _expected[_gesture.length];
    if (corner != next) {
      _resetGesture();
      // Wrong sequence: if this corner is start of sequence, begin anew.
      if (corner == _expected.first) {
        _gesture.add(corner);
        _gestureTimer?.cancel();
        _gestureTimer = Timer(const Duration(seconds: 10), _resetGesture);
      }
      return;
    }

    _gesture.add(corner);
    if (_gesture.length == _expected.length) {
      _resetGesture();
      context.read<AppState>().unlockChatCover();
      if (mounted) Navigator.of(context).pop();
    } else {
      setState(() {});
    }
  }

  void _resetGesture() {
    _gestureTimer?.cancel();
    _gesture.clear();
    if (mounted) setState(() {});
  }

  void _prev() {
    if (_pageIndex <= 0) return;
    setState(() => _pageIndex -= 1);
    _resetGesture();
  }

  void _next() {
    if (_pageIndex >= _pages.length - 1) return;
    setState(() => _pageIndex += 1);
    _resetGesture();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3EAD8),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3EAD8),
        elevation: 0,
        foregroundColor: const Color(0xFF3D2C1E),
        title: Text(widget.book.title),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _onTapDown(d, size),
                  onHorizontalDragEnd: (d) {
                    if ((d.primaryVelocity ?? 0) < -200) {
                      _next();
                    } else if ((d.primaryVelocity ?? 0) > 200) {
                      _prev();
                    }
                  },
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 8, 22, 56),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                child: Text(
                                  _pages[_pageIndex],
                                  style: const TextStyle(
                                    fontSize: 18,
                                    height: 1.7,
                                    color: Color(0xFF2C2118),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 12,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton(onPressed: _prev, child: const Text('上一页')),
                            Text(
                              '${_pageIndex + 1} / ${_pages.length}',
                              style: const TextStyle(color: Color(0xFF7A6A58)),
                            ),
                            TextButton(onPressed: _next, child: const Text('下一页')),
                          ],
                        ),
                      ),
                      if (_flashCorner != null)
                        Positioned(
                          left: (_flashCorner!.dx - 50).clamp(0, size.width - 100),
                          top: (_flashCorner!.dy - 50).clamp(0, size.height - 100),
                          width: 100,
                          height: 100,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              opacity: 1,
                              duration: const Duration(milliseconds: 80),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.22),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

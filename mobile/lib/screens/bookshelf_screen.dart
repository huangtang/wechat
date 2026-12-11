import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/book_store.dart';
import 'reader_screen.dart';

class BookshelfScreen extends StatefulWidget {
  const BookshelfScreen({super.key});

  @override
  State<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends State<BookshelfScreen> {
  String? _error;

  Future<void> _import() async {
    setState(() => _error = null);
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'txt',
        'text',
        'md',
        'markdown',
        'log',
        'csv',
        'json',
        'html',
        'htm',
      ],
      withData: false,
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) {
      setState(() => _error = '无法读取所选文件');
      return;
    }
    final store = context.read<AppState>().books;
    try {
      await store.importLocalFile(
        path,
        displayName: result.files.single.name,
      );
      if (!mounted) return;
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final books = state.books.books;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F1E7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F1E7),
        elevation: 0,
        title: const Text(
          '静读',
          style: TextStyle(
            color: Color(0xFF3D2C1E),
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            tooltip: '导入本地图书',
            onPressed: _import,
            icon: const Icon(Icons.add, color: Color(0xFF3D2C1E)),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 16,
                crossAxisSpacing: 12,
                childAspectRatio: 0.62,
              ),
              itemCount: books.length,
              itemBuilder: (context, index) {
                final book = books[index];
                return _BookCover(
                  book: book,
                  onOpen: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ReaderScreen(book: book)),
                    );
                  },
                  onDelete: book.builtin
                      ? null
                      : () async {
                          await state.books.removeBook(book.id);
                          setState(() {});
                        },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BookCover extends StatelessWidget {
  final BookItem book;
  final VoidCallback onOpen;
  final VoidCallback? onDelete;

  const _BookCover({
    required this.book,
    required this.onOpen,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      onLongPress: onDelete,
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: book.builtin
                      ? const [Color(0xFF8B5E3C), Color(0xFF5C3A21)]
                      : const [Color(0xFF4A6741), Color(0xFF2F4A2C)],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(10),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  book.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            book.builtin ? '内置' : book.format.toUpperCase(),
            style: const TextStyle(fontSize: 11, color: Color(0xFF7A6A58)),
          ),
        ],
      ),
    );
  }
}

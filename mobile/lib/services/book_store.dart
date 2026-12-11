import 'dart:convert';
import 'dart:io';

import 'package:charset_converter/charset_converter.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BookItem {
  final String id;
  final String title;
  final String path;
  final bool builtin;
  final String format;

  const BookItem({
    required this.id,
    required this.title,
    required this.path,
    required this.builtin,
    required this.format,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'path': path,
        'builtin': builtin,
        'format': format,
      };

  factory BookItem.fromJson(Map<String, dynamic> json) => BookItem(
        id: json['id'] as String,
        title: json['title'] as String,
        path: json['path'] as String,
        builtin: json['builtin'] == true,
        format: json['format'] as String? ?? 'txt',
      );
}

class BookStore {
  static const builtinId = 'builtin_quiet_hours';
  static const _prefsKey = 'bookshelf_v1';
  static const charsPerPage = 280;

  List<BookItem> books = [];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    final list = <BookItem>[];
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      for (final item in decoded) {
        list.add(BookItem.fromJson(item as Map<String, dynamic>));
      }
    }
    if (!list.any((b) => b.id == builtinId)) {
      list.insert(
        0,
        const BookItem(
          id: builtinId,
          title: '静读时刻',
          path: 'assets/books/builtin_quiet_hours.txt',
          builtin: true,
          format: 'txt',
        ),
      );
    }
    books = list;
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(books.map((b) => b.toJson()).toList()),
    );
  }

  Future<BookItem?> importLocalFile(String sourcePath, {String? displayName}) async {
    final ext = p.extension(sourcePath).toLowerCase().replaceFirst('.', '');
    final allowed = {'txt', 'text', 'md', 'markdown', 'log', 'csv', 'json', 'html', 'htm'};
    if (!allowed.contains(ext) && ext.isNotEmpty) {
      // Still try as text for unknown extensions commonly used as ebooks in plain form.
      if (!{'epub', 'pdf', 'mobi', 'azw', 'azw3'}.contains(ext)) {
        // allow attempt
      } else {
        throw Exception('暂不支持解析 $ext，请导入 txt / md 等文本格式');
      }
    }

    final docs = await getApplicationDocumentsDirectory();
    final booksDir = Directory(p.join(docs.path, 'books'));
    await booksDir.create(recursive: true);
    final id = 'local_${DateTime.now().millisecondsSinceEpoch}';
    final filename = '$id.${ext.isEmpty ? 'txt' : ext}';
    final dest = p.join(booksDir.path, filename);
    await File(sourcePath).copy(dest);

    final title = displayName?.trim().isNotEmpty == true
        ? displayName!.trim()
        : p.basenameWithoutExtension(sourcePath);
    final item = BookItem(
      id: id,
      title: title,
      path: dest,
      builtin: false,
      format: ext.isEmpty ? 'txt' : ext,
    );
    books = [...books, item];
    await _persist();
    return item;
  }

  Future<void> removeBook(String id) async {
    if (id == builtinId) return;
    final item = books.cast<BookItem?>().firstWhere((b) => b?.id == id, orElse: () => null);
    if (item != null && !item.builtin) {
      try {
        final f = File(item.path);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    books = books.where((b) => b.id != id).toList();
    await _persist();
  }

  Future<String> readRawText(BookItem book) async {
    if (book.builtin) {
      return rootBundle.loadString(book.path);
    }
    final file = File(book.path);
    final bytes = await file.readAsBytes();
    try {
      return utf8.decode(bytes);
    } catch (_) {
      try {
        return await CharsetConverter.decode('gbk', bytes);
      } catch (_) {
        return latin1.decode(bytes, allowInvalid: true);
      }
    }
  }

  Future<List<String>> paginate(BookItem book) async {
    final text = (await readRawText(book))
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .trim();
    if (text.isEmpty) return ['（空书）'];
    final pages = <String>[];
    final buffer = StringBuffer();
    var count = 0;
    for (final rune in text.runes) {
      buffer.writeCharCode(rune);
      count++;
      if (count >= charsPerPage) {
        pages.add(buffer.toString().trim());
        buffer.clear();
        count = 0;
      }
    }
    if (buffer.isNotEmpty) {
      pages.add(buffer.toString().trim());
    }
    // Ensure at least 12 pages for builtin unlock gesture demo.
    if (book.builtin && pages.length < 12) {
      while (pages.length < 12) {
        pages.add('（续页 ${pages.length + 1}）\n\n夜色更深了一些。你翻过这一页，只为把故事读完整。');
      }
    }
    return pages;
  }
}

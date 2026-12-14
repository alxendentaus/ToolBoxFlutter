import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// 一个文件条目
class FileEntry {
  final FileSystemEntity entity;
  FileEntry(this.entity);

  String get name => entity.path.split(Platform.pathSeparator).last;
  bool get isDir => entity is Directory;
  IconDataKey get icon => _pickIcon(this);
}

/// 图标种类（用字符串枚举，避免 UI 层依赖 dart:io 的图标映射）
enum IconDataKey { folder, image, video, audio, pdf, doc, archive, file }

IconDataKey _pickIcon(FileEntry e) {
  if (e.isDir) return IconDataKey.folder;
  final ext = e.name.split('.').last.toLowerCase();
  if (['jpg', 'jpeg', 'png', 'gif', 'heic', 'webp'].contains(ext)) return IconDataKey.image;
  if (['mp4', 'mov', 'avi', 'mkv'].contains(ext)) return IconDataKey.video;
  if (['mp3', 'wav', 'aac', 'm4a', 'flac'].contains(ext)) return IconDataKey.audio;
  if (ext == 'pdf') return IconDataKey.pdf;
  if (['txt', 'md', 'docx', 'pages'].contains(ext)) return IconDataKey.doc;
  if (['zip', 'rar', '7z'].contains(ext)) return IconDataKey.archive;
  return IconDataKey.file;
}

/// 沙盒文件管理器：根目录固定在 App 的 Documents 目录。
class FileStore with ChangeNotifier {
  late final Directory root;
  late Directory current;
  final List<Directory> _navStack = [];
  List<FileEntry> _files = [];

  List<FileEntry> get files => List.unmodifiable(_files);
  bool get canGoBack => _navStack.isNotEmpty;
  String get currentTitle => current.path == root.path ? '文件管理' : current.path.split(Platform.pathSeparator).last;

  Future<void> init() async {
    root = await getApplicationDocumentsDirectory();
    current = root;
    await refresh();
  }

  Future<void> refresh() async {
    final list = <FileEntry>[];
    try {
      final entities = current.listSync();
      for (final e in entities) {
        list.add(FileEntry(e));
      }
    } catch (e) {
      debugPrint('读取目录失败: $e');
    }
    list.sort((a, b) {
      if (a.isDir != b.isDir) return a.isDir ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    _files = list;
    notifyListeners();
  }

  void navigate(Directory dir) {
    _navStack.add(current);
    current = dir;
    refresh();
  }

  void goBack() {
    if (_navStack.isEmpty) return;
    current = _navStack.removeLast();
    refresh();
  }

  void goRoot() {
    _navStack.clear();
    current = root;
    refresh();
  }

  Future<bool> createFolder(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    final target = Directory('${current.path}${Platform.pathSeparator}$trimmed');
    if (await target.exists()) return false;
    try {
      await target.create();
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> rename(FileEntry entry, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return false;
    final parent = entry.entity.parent.path;
    final target = '${parent}${Platform.pathSeparator}$trimmed';
    if (await FileSystemEntity.type(target) != FileSystemEntityType.notFound) return false;
    try {
      await entry.entity.rename(target);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> delete(FileEntry entry) async {
    try {
      await entry.entity.delete(recursive: true);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 把外部文件复制进当前目录（重名时自动加后缀）
  Future<int> importFiles(List<String> paths) async {
    int count = 0;
    for (final path in paths) {
      final source = File(path);
      if (!await source.exists()) continue;
      final dest = _uniqueDestination(source.path.split(Platform.pathSeparator).last);
      try {
        await source.copy(dest.path);
        count++;
      } catch (_) {}
    }
    await refresh();
    return count;
  }

  File _uniqueDestination(String name) {
    var candidate = File('${current.path}${Platform.pathSeparator}$name');
    if (!candidate.existsSync()) return candidate;
    final ext = name.contains('.') ? name.split('.').last : '';
    final base = ext.isEmpty ? name : name.substring(0, name.lastIndexOf('.'));
    var i = 2;
    while (true) {
      final newName = ext.isEmpty ? '$base $i' : '$base $i.$ext';
      candidate = File('${current.path}${Platform.pathSeparator}$newName');
      if (!candidate.existsSync()) return candidate;
      i++;
    }
  }

  String get totalUsage {
    int bytes = 0;
    for (final e in _files) {
      if (!e.isDir) {
        try {
          bytes += (e.entity as File).lengthSync();
        } catch (_) {}
      }
    }
    return _formatBytes(bytes);
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  static String formatFileSize(FileEntry e) {
    if (e.isDir) return '--';
    try {
      return _formatBytes((e.entity as File).lengthSync());
    } catch (_) {
      return '--';
    }
  }
}

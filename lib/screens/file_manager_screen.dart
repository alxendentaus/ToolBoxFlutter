import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/file_store.dart';

class FileManagerScreen extends StatefulWidget {
  const FileManagerScreen({super.key});

  @override
  State<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends State<FileManagerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FileStore>().refresh();
    });
  }

  IconData _iconFor(IconDataKey k) {
    switch (k) {
      case IconDataKey.folder:
        return Icons.folder;
      case IconDataKey.image:
        return Icons.image;
      case IconDataKey.video:
        return Icons.video_file;
      case IconDataKey.audio:
        return Icons.audio_file;
      case IconDataKey.pdf:
        return Icons.picture_as_pdf;
      case IconDataKey.doc:
        return Icons.description;
      case IconDataKey.archive:
        return Icons.archive;
      case IconDataKey.file:
        return Icons.insert_drive_file;
    }
  }

  Color _colorFor(IconDataKey k, ColorScheme cs) {
    switch (k) {
      case IconDataKey.folder:
        return Colors.blue;
      case IconDataKey.image:
        return Colors.green;
      case IconDataKey.video:
        return Colors.purple;
      case IconDataKey.audio:
        return Colors.pink;
      case IconDataKey.archive:
        return Colors.orange;
      default:
        return cs.outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FileStore>();
    final files = store.files;

    return Scaffold(
      appBar: AppBar(
        title: Text(store.currentTitle),
        leading: store.canGoBack
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: store.goBack,
              )
            : null,
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => _onMenu(v, context, store),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'new', child: Row(children: [Icon(Icons.create_new_folder), SizedBox(width: 12), Text('新建文件夹')])),
              PopupMenuItem(value: 'import', child: Row(children: [Icon(Icons.file_download), SizedBox(width: 12), Text('导入文件')])),
              PopupMenuItem(value: 'root', child: Row(children: [Icon(Icons.home), SizedBox(width: 12), Text('回到根目录')])),
            ],
          ),
        ],
      ),
      body: files.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.folder_off, size: 72, color: Theme.of(context).colorScheme.outline),
                  const SizedBox(height: 16),
                  const Text('这个文件夹是空的'),
                  const SizedBox(height: 8),
                  Text(
                    '点右上角导入文件，或新建文件夹',
                    style: TextStyle(color: Theme.of(context).colorScheme.outline),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: files.length + 1,
              itemBuilder: (context, i) {
                if (i == files.length) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        '共 ${files.length} 项 · ${store.totalUsage}',
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.outline),
                      ),
                    ),
                  );
                }
                final e = files[i];
                return ListTile(
                  leading: Icon(_iconFor(e.icon), color: _colorFor(e.icon, Theme.of(context).colorScheme)),
                  title: Text(e.name),
                  subtitle: e.isDir ? null : Text(FileStore.formatFileSize(e), style: const TextStyle(fontSize: 12)),
                  trailing: e.isDir
                      ? const Icon(Icons.chevron_right)
                          : IconButton(
                          icon: const Icon(Icons.ios_share),
                          onPressed: () => SharePlus.instance.share(
                              ShareParams(files: [XFile(e.entity.path)])),
                        ),
                  onTap: e.isDir
                      ? () => store.navigate(e.entity as Directory)
                      : null,
                  onLongPress: () => _showActions(context, store, e),
                );
              },
            ),
    );
  }

  void _showActions(BuildContext context, FileStore store, FileEntry e) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('重命名'),
              onTap: () {
                Navigator.pop(context);
                _renameDialog(context, store, e);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('删除', style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(context);
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('确认删除？'),
                    content: Text('将删除「${e.name}」'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
                    ],
                  ),
                );
                if (confirm == true) await store.delete(e);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _renameDialog(BuildContext context, FileStore store, FileEntry e) {
    final ctrl = TextEditingController(text: e.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重命名'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              final ok = await store.rename(e, ctrl.text);
              if (!ok && ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('重命名失败：名称可能重复')));
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _onMenu(String v, BuildContext context, FileStore store) {
    switch (v) {
      case 'new':
        _createFolderDialog(context, store);
        break;
      case 'import':
        _importFiles(store);
        break;
      case 'root':
        store.goRoot();
        break;
    }
  }

  void _createFolderDialog(BuildContext context, FileStore store) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建文件夹'),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: '文件夹名称')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              await store.createFolder(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('创建'),
          ),
        ],
      ),
    );
  }

  Future<void> _importFiles(FileStore store) async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result == null) return;
    final paths = result.files.where((f) => f.path != null).map((f) => f.path!).toList();
    final count = await store.importFiles(paths);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('已导入 $count 个文件')));
    }
  }
}

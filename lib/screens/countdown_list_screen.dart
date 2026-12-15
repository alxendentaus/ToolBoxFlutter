import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/countdown_event.dart';
import '../services/countdown_store.dart';
import 'countdown_edit_screen.dart';

class CountdownListScreen extends StatefulWidget {
  const CountdownListScreen({super.key});

  @override
  State<CountdownListScreen> createState() => _CountdownListScreenState();
}

class _CountdownListScreenState extends State<CountdownListScreen> {
  @override
  void initState() {
    super.initState();
    // 每秒刷新一次，让倒计时数字走动
    _ticker = Stream.periodic(const Duration(seconds: 1), (i) => i)
        .listen((_) => setState(() {}));
  }

  late final StreamSubscription<int> _ticker;

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Color _tint(String hex) {
    final v = int.tryParse(hex.replaceAll('#', ''), radix: 16) ?? 0x5B84FF;
    return Color(0xFF000000 | v);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<CountdownStore>();
    final events = store.sortedEvents;

    return Scaffold(
      appBar: AppBar(
        title: const Text('倒计时'),
        centerTitle: true,
      ),
      body: events.isEmpty ? _emptyState(context) : _list(context, events),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(context, null),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _emptyState(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.hourglass_empty, size: 84, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text('还没有倒计时', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              '点右下角 + 添加一个\n比如生日、考试、发工资的日子',
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ],
        ),
      );

  Widget _list(BuildContext context, List<CountdownEvent> events) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: events.length + (events.any((e) => e.isExpired) ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == events.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: TextButton(
                onPressed: () => context.read<CountdownStore>().clearExpired(),
                child: const Text('清除已到期'),
              ),
            ),
          );
        }
        final e = events[i];
        return _buildCard(context, e);
      },
    );
  }

  Widget _buildCard(BuildContext context, CountdownEvent e) {
    final p = e.parts;
    final expired = e.isExpired;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openEditor(context, e),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(e.emoji, style: const TextStyle(fontSize: 34)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${e.targetDate.year}-${_two(e.targetDate.month)}-${_two(e.targetDate.day)} '
                      '${_two(e.targetDate.hour)}:${_two(e.targetDate.minute)}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.outline,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (expired)
                Text('已到期', style: TextStyle(color: Theme.of(context).colorScheme.error))
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (p.d > 0) _block(context, '${p.d}', '天', _tint(e.tint)),
                    _block(context, _two(p.h), '时', _tint(e.tint)),
                    _block(context, _two(p.m), '分', _tint(e.tint)),
                    _block(context, _two(p.s), '秒', _tint(e.tint)),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _block(BuildContext context, String value, String unit, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          Text(unit, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline)),
        ],
      ),
    );
  }

  void _openEditor(BuildContext context, CountdownEvent? event) async {
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(builder: (_) => CountdownEditScreen(event: event)),
    );
    if (result == null || !context.mounted) return;
    final store = context.read<CountdownStore>();
    if (result is Map && result['delete'] == true) {
      await store.delete(result['event'] as CountdownEvent);
      return;
    }
    if (result is CountdownEvent) {
      if (event == null) {
        await store.add(result);
      } else {
        await store.update(result);
      }
    }
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}

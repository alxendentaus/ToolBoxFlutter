import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/countdown_event.dart';

class CountdownEditScreen extends StatefulWidget {
  final CountdownEvent? event;
  const CountdownEditScreen({super.key, this.event});

  @override
  State<CountdownEditScreen> createState() => _CountdownEditScreenState();
}

class _CountdownEditScreenState extends State<CountdownEditScreen> {
  late final TextEditingController _title;
  late DateTime _target;
  late String _emoji;
  late String _tint;

  static const emojis = ['⏳', '🎂', '🎉', '📅', '✈️', '💰', '🎓', '💍', '🏖️', '🎄'];
  static const colors = ['#5B84FF', '#FF6B6B', '#22C55E', '#F59E0B', '#A855F7', '#EC4899'];

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _title = TextEditingController(text: e?.title ?? '');
    _target = e?.targetDate ?? DateTime.now().add(const Duration(days: 1));
    _emoji = e?.emoji ?? '⏳';
    _tint = e?.tint ?? '#5B84FF';
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Color _color(String hex) {
    final v = int.tryParse(hex.replaceAll('#', ''), radix: 16) ?? 0x5B84FF;
    return Color(0xFF000000 | v);
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final result = CountdownEvent(
      id: widget.event?.id,
      title: title,
      emoji: _emoji,
      targetDate: _target,
      tint: _tint,
      createdAt: widget.event?.createdAt,
    );
    Navigator.pop(context, result);
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _target,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_target),
    );
    if (time == null) return;
    setState(() {
      _target = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.event != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? '编辑倒计时' : '新建倒计时'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _title.text.trim().isEmpty ? null : _save,
            tooltip: '保存',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: '名称',
                hintText: '例如：圣诞节',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 24),
            Text('图标', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: emojis.map((e) {
                return ChoiceChip(
                  label: Text(e, style: const TextStyle(fontSize: 22)),
                  selected: _emoji == e,
                  onSelected: (_) => setState(() => _emoji = e),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text('目标时间', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(border: OutlineInputBorder()),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today),
                    const SizedBox(width: 12),
                    Text(DateFormat('yyyy-MM-dd  HH:mm').format(_target)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('颜色', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: colors.map((c) {
                final selected = _tint == c;
                return GestureDetector(
                  onTap: () => setState(() => _tint = c),
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: selected ? Border.all(color: _color(c), width: 3) : null,
                    ),
                    child: CircleAvatar(backgroundColor: _color(c), radius: 16),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
            if (isEdit)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('删除倒计时？'),
                        content: const Text('删除后无法恢复'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('取消')),
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('删除')),
                        ],
                      ),
                    );
                    if (confirm == true && context.mounted) {
                      Navigator.pop(context, {'delete': true, 'event': widget.event});
                    }
                  },
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text('删除', style: TextStyle(color: Colors.red)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

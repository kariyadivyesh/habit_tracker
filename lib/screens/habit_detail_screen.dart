import 'package:flutter/material.dart';

import '../database.dart';

class HabitDetailScreen extends StatefulWidget {
  final Habit habit;

  const HabitDetailScreen({super.key, required this.habit});

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  final HabitDb _db = HabitDb.instance;
  int _streak = 0;
  bool _loading = true;

  List<HabitLog> _logs = [];
  final TextEditingController _noteController = TextEditingController();
  DateTime _noteDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    if (widget.habit.id == null) return;
    final logs = await _db.getLogsForHabit(widget.habit.id!);

    int streak = 0;
    DateTime expected = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    for (final log in logs.reversed) {
      final logDate = HabitDateUtils.dateFromString(log.date);
      final normalizedLog =
          DateTime(logDate.year, logDate.month, logDate.day);
      final normalizedExpected =
          DateTime(expected.year, expected.month, expected.day);

      if (normalizedLog.isAfter(normalizedExpected)) {
        continue;
      }
      if (normalizedLog == normalizedExpected && log.isDone) {
        streak++;
        expected = normalizedExpected.subtract(const Duration(days: 1));
      } else if (normalizedLog.isBefore(normalizedExpected)) {
        break;
      }
    }

    _logs = logs;
    await _loadNoteForDate(_noteDate);

    setState(() {
      _streak = streak;
      _loading = false;
    });
  }

  Future<void> _loadNoteForDate(DateTime date) async {
    if (widget.habit.id == null) return;
    final dateStr = HabitDateUtils.dateToString(date);
    final note = await _db.getNoteForDate(widget.habit.id!, dateStr);
    _noteController.text = note ?? '';
  }

  Future<void> _saveNote() async {
    if (widget.habit.id == null) return;
    final text = _noteController.text.trim();
    final dateStr = HabitDateUtils.dateToString(_noteDate);
    await _db.setNoteForDate(widget.habit.id!, dateStr, text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Note saved')),
    );
  }

  Color _heatColorForDate(DateTime d) {
    if (d.isAfter(DateTime.now())) {
      return Colors.transparent;
    }
    final match = _logs.firstWhere(
      (l) => HabitDateUtils.dateFromString(l.date).year == d.year &&
          HabitDateUtils.dateFromString(l.date).month == d.month &&
          HabitDateUtils.dateFromString(l.date).day == d.day &&
          l.isDone,
      orElse: () => HabitLog(habitId: widget.habit.id ?? 0, date: '', isDone: false),
    );
    if (!match.isDone) {
      return Colors.grey.withOpacity(0.15);
    }
    // Simple 2-level: done = green
    return Colors.green.withOpacity(0.7);
  }

  Widget _buildHeatmap() {
    final today = DateTime.now();
    final List<DateTime> days = List.generate(
      21,
      (i) {
        final d = today.subtract(Duration(days: 20 - i));
        return DateTime(d.year, d.month, d.day);
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Last 21 days',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: days.map((d) {
            return Tooltip(
              message:
                  HabitDateUtils.dateToString(d),
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: _heatColorForDate(d),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: Colors.grey.withOpacity(0.2),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMonthlyCalendar() {
    final now = DateTime.now();
    final start = HabitDateUtils.startOfMonth(now);
    final end = HabitDateUtils.endOfMonth(now);

    final firstWeekday = start.weekday; // 1..7
    final totalDays = end.day;

    final List<Widget> cells = [];

    // blank cells before first day
    for (int i = 1; i < firstWeekday; i++) {
      cells.add(const SizedBox.shrink());
    }

    for (int day = 1; day <= totalDays; day++) {
      final d = DateTime(now.year, now.month, day);
      final color = _heatColorForDate(d);

      final isToday = d.year == now.year &&
          d.month == now.month &&
          d.day == now.day;

      cells.add(Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: color == Colors.transparent ? null : color,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isToday ? Colors.teal : Colors.grey.withOpacity(0.2),
            width: isToday ? 1.5 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          day.toString(),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'This month',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: cells,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.habit;

    return Scaffold(
      appBar: AppBar(
        title: Text(h.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete habit?'),
                      content: const Text(
                        'This will remove the habit and its history.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  ) ??
                  false;
              if (!confirm) return;
              if (h.id != null) {
                await _db.deleteHabit(h.id!);
              }
              if (mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: Color(h.color),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              h.category,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Created on: ${HabitDateUtils.dateToString(h.createdAt)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Current streak: $_streak day${_streak == 1 ? '' : 's'}',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),
                  _buildHeatmap(),
                  const SizedBox(height: 24),
                  _buildMonthlyCalendar(),
                  const SizedBox(height: 24),
                  Text(
                    'Daily note',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        HabitDateUtils.dateToString(_noteDate),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _noteDate,
                            firstDate:
                                h.createdAt.subtract(const Duration(days: 365)),
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setState(() {
                              _noteDate = picked;
                            });
                            await _loadNoteForDate(picked);
                          }
                        },
                        icon: const Icon(Icons.calendar_today_rounded, size: 18),
                        label: const Text('Change date'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _noteController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Write something about today...',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: _saveNote,
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: const Text('Save note'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database.dart';
import '../widgets/habit_tile.dart';
import 'add_edit_habit_screen.dart';
import 'habit_detail_screen.dart';
import 'stats_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDark;
  final String userName;

  const HomeScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDark,
    required this.userName,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final HabitDb _db = HabitDb.instance;

  bool _loading = true;
  List<Habit> _habits = [];
  Map<int, bool> _dayDone = {};
  DateTime _selectedDate = DateTime.now();
  TimeOfDay? _reminderTime;

  @override
  void initState() {
    super.initState();
    _loadReminderTime();
    _loadData();
  }

  Future<void> _loadReminderTime() async {
    final prefs = await SharedPreferences.getInstance();
    final hour = prefs.getInt('reminder_hour');
    final minute = prefs.getInt('reminder_minute');
    if (hour != null && minute != null) {
      setState(() {
        _reminderTime = TimeOfDay(hour: hour, minute: minute);
      });
    }
  }

  Future<void> _saveReminderTime(TimeOfDay time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reminder_hour', time.hour);
    await prefs.setInt('reminder_minute', time.minute);
    setState(() {
      _reminderTime = time;
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Daily reminder set at ${time.format(context)}',
        ),
      ),
    );
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      await _saveReminderTime(picked);
    }
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final habits = await _db.getActiveHabits();
    final String dateStr = HabitDateUtils.dateToString(_selectedDate);

    final Map<int, bool> doneMap = {};
    for (final h in habits) {
      if (h.id == null) continue;
      final log = await _db.getLogForDate(h.id!, dateStr);
      doneMap[h.id!] = log?.isDone ?? false;
    }

    setState(() {
      _habits = habits;
      _dayDone = doneMap;
      _loading = false;
    });
  }

  bool _isForDate(Habit h, DateTime date) {
    if (h.frequencyType == 'daily') return true;
    final w = date.weekday; // 1..7
    return h.daysOfWeek.contains(w);
  }

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> _toggleHabit(Habit h) async {
    if (h.id == null) return;
    final dateStr = HabitDateUtils.dateToString(_selectedDate);
    await _db.toggleHabitForDate(h.id!, dateStr);
    await _loadData();
  }

  Future<void> _openAddHabit([Habit? habit]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddEditHabitScreen(existing: habit),
      ),
    );
    if (changed == true) {
      await _loadData();
    }
  }

  void _openStats() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StatsScreen(habits: _habits),
      ),
    );
  }

  void _openHabitDetail(Habit habit) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HabitDetailScreen(habit: habit),
      ),
    );
  }

  bool _shouldShowReminderBanner(List<Habit> visibleHabits) {
    if (_reminderTime == null) return false;
    if (!_isSameDate(_selectedDate, DateTime.now())) return false;
    if (visibleHabits.isEmpty) return false;

    final now = TimeOfDay.fromDateTime(DateTime.now());
    final r = _reminderTime!;
    final afterTime =
        now.hour > r.hour || (now.hour == r.hour && now.minute >= r.minute);

    final anyNotDone = visibleHabits.any((h) {
      if (h.id == null) return false;
      return !(_dayDone[h.id!] ?? false);
    });

    return afterTime && anyNotDone;
  }

  Widget _buildWeekStrip() {
    final theme = Theme.of(context);
    final today = DateTime.now();
    final start = HabitDateUtils.startOfWeek(today);
    final dates = List.generate(
      7,
      (i) => DateTime(start.year, start.month, start.day + i),
    );

    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: SizedBox(
        height: 70,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: dates.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final d = dates[index];
            final isSelected = _isSameDate(d, _selectedDate);
            final isToday = _isSameDate(d, today);

            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedDate = d;
                });
                _loadData();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.surface,
                  border: isToday && !isSelected
                      ? Border.all(
                          color: theme.colorScheme.primary,
                          width: 1.5,
                        )
                      : null,
                ),
                padding:
                    const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      labels[index],
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: isSelected
                            ? Colors.white
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      d.day.toString().padLeft(2, '0'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildReminderBanner(List<Habit> visibleHabits) {
    if (!_shouldShowReminderBanner(visibleHabits)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: const Icon(Icons.notifications_active_rounded),
        title: const Text('Reminder'),
        subtitle: Text(
          _reminderTime == null
              ? 'Set a daily reminder time.'
              : 'Don\'t forget to complete your habits for today!',
        ),
        trailing: TextButton(
          onPressed: _pickReminderTime,
          child: const Text('Edit time'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visibleHabits =
        _habits.where((h) => _isForDate(h, _selectedDate)).toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hi, ${widget.userName} 👋',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              "Let's build your habits today",
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            icon: Icon(
              widget.isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
            onPressed: widget.onToggleTheme,
          ),
          IconButton(
            tooltip: 'Set reminder',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: _pickReminderTime,
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: _openStats,
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.surface,
              theme.colorScheme.surfaceContainerHighest,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        _isSameDate(_selectedDate, DateTime.now())
                            ? "Today's habits"
                            : 'Habits for ${HabitDateUtils.dateToString(_selectedDate)}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildWeekStrip(),
                      const SizedBox(height: 8),
                      _buildReminderBanner(visibleHabits),
                      Expanded(
                        child: visibleHabits.isEmpty
                            ? const Center(
                                child: Text(
                                  'No habits for this day.\nTap + to add one.',
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : RefreshIndicator(
                                onRefresh: _loadData,
                                child: ListView.builder(
                                  padding:
                                      const EdgeInsets.only(bottom: 80),
                                  itemCount: visibleHabits.length,
                                  itemBuilder: (context, index) {
                                    final h = visibleHabits[index];
                                    final done = _dayDone[h.id] ?? false;
                                    return HabitTile(
                                      habit: h,
                                      isDoneToday: done,
                                      onToggle: () => _toggleHabit(h),
                                      onTap: () => _openHabitDetail(h),
                                      onLongPress: () => _openAddHabit(h),
                                    );
                                  },
                                ),
                              ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddHabit(),
        icon: const Icon(Icons.add),
        label: const Text('New habit'),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../database.dart';

class StatsScreen extends StatefulWidget {
  final List<Habit> habits;

  const StatsScreen({super.key, required this.habits});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final HabitDb _db = HabitDb.instance;
  int _weekCompleted = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final now = DateTime.now();
    final start = HabitDateUtils.startOfWeek(now);
    final end = HabitDateUtils.endOfWeek(now);
    final count = await _db.getCompletedCountInRange(
      HabitDateUtils.dateToString(start),
      HabitDateUtils.dateToString(end),
    );
    setState(() {
      _weekCompleted = count;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = widget.habits.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stats'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This week',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 32),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Total completed'),
                              Text(
                                '$_weekCompleted',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Active habits: $activeCount',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
      ),
    );
  }
}

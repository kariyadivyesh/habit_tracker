import 'package:flutter/material.dart';

import '../database.dart';

class HabitTile extends StatelessWidget {
  final Habit habit;
  final bool isDoneToday;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const HabitTile({
    super.key,
    required this.habit,
    required this.isDoneToday,
    required this.onToggle,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Color(habit.color),
          child: Icon(
            isDoneToday ? Icons.check : Icons.circle_outlined,
            color: Colors.white,
          ),
        ),
        title: Text(habit.name),
        subtitle: Text(
          habit.frequencyType == 'daily' ? 'Every day' : 'Specific days',
        ),
        trailing: IconButton(
          icon: Icon(
            isDoneToday
                ? Icons.check_box_rounded
                : Icons.check_box_outline_blank_rounded,
          ),
          onPressed: onToggle,
        ),
        onTap: onTap,
        onLongPress: onLongPress,
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../database.dart';

class AddEditHabitScreen extends StatefulWidget {
  final Habit? existing;

  const AddEditHabitScreen({super.key, this.existing});

  @override
  State<AddEditHabitScreen> createState() => _AddEditHabitScreenState();
}

class _AddEditHabitScreenState extends State<AddEditHabitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _frequencyType = 'daily';
  List<int> _daysOfWeek = [];
  int _selectedColor = Colors.teal.value;

  // NEW:
  String _category = 'Other';
  String _iconName = 'check';

  final HabitDb _db = HabitDb.instance;

  final List<String> _categories = [
    'Morning',
    'Fitness',
    'Study',
    'Health',
    'Productivity',
    'Other',
  ];

  final Map<String, IconData> _iconMap = {
    'check': Icons.check_rounded,
    'reading': Icons.menu_book_rounded,
    'workout': Icons.fitness_center_rounded,
    'water': Icons.water_drop_rounded,
    'study': Icons.school_rounded,
    'yoga': Icons.self_improvement_rounded,
    'sleep': Icons.bedtime_rounded,
  };

  @override
  void initState() {
    super.initState();
    final h = widget.existing;
    if (h != null) {
      _nameController.text = h.name;
      _frequencyType = h.frequencyType;
      _daysOfWeek = List.of(h.daysOfWeek);
      _selectedColor = h.color;
      _category = h.category;
      _iconName = h.iconName;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final existing = widget.existing;

    final habit = Habit(
      id: existing?.id,
      name: _nameController.text.trim(),
      color: _selectedColor,
      frequencyType: _frequencyType,
      daysOfWeek: _frequencyType == 'daily' ? [] : _daysOfWeek,
      createdAt: existing?.createdAt ?? now,
      isArchived: existing?.isArchived ?? false,
      category: _category,
      iconName: _iconName,
    );

    if (existing == null) {
      await _db.insertHabit(habit);
    } else {
      await _db.updateHabit(habit);
    }

    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Habit' : 'New Habit'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Habit name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.edit_rounded),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const Text('Category'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _categories.map((cat) {
                  final selected = _category == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _category = cat;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text('Icon'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _iconMap.entries.map((entry) {
                  final selected = _iconName == entry.key;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _iconName = entry.key;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        entry.value,
                        size: 26,
                        color: selected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text('Frequency'),
              const SizedBox(height: 8),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Daily'),
                    selected: _frequencyType == 'daily',
                    onSelected: (_) {
                      setState(() {
                        _frequencyType = 'daily';
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Specific days'),
                    selected: _frequencyType == 'specific',
                    onSelected: (_) {
                      setState(() {
                        _frequencyType = 'specific';
                      });
                    },
                  ),
                ],
              ),
              if (_frequencyType == 'specific') ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  children: List.generate(7, (index) {
                    final day = index + 1;
                    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                    final selected = _daysOfWeek.contains(day);
                    return FilterChip(
                      label: Text(labels[index]),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          if (selected) {
                            _daysOfWeek.remove(day);
                          } else {
                            _daysOfWeek.add(day);
                          }
                        });
                      },
                    );
                  }),
                ),
              ],
              const SizedBox(height: 16),
              const Text('Color'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  Colors.teal,
                  Colors.blue,
                  Colors.purple,
                  Colors.orange,
                  Colors.pink,
                  Colors.green,
                  Colors.amber,
                ].map((color) {
                  final selected = _selectedColor == color.value;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedColor = color.value;
                      });
                    },
                    child: CircleAvatar(
                      backgroundColor: color,
                      child: selected
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _save,
                  child: Text(isEditing ? 'Save changes' : 'Create habit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

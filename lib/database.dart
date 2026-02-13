import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

/// -------------------- MODELS --------------------

class Habit {
  final int? id;
  final String name;
  final int color; // Color as int
  final String frequencyType; // 'daily' or 'specific'
  final List<int> daysOfWeek; // 1=Mon..7=Sun
  final DateTime createdAt;
  final bool isArchived;

  // NEW:
  final String category; // Morning, Fitness, Study, Health, Productivity, Other
  final String iconName; // e.g. 'reading', 'workout', 'water', etc.

  Habit({
    this.id,
    required this.name,
    required this.color,
    required this.frequencyType,
    required this.daysOfWeek,
    required this.createdAt,
    this.isArchived = false,
    this.category = 'Other',
    this.iconName = 'check',
  });

  Habit copyWith({
    int? id,
    String? name,
    int? color,
    String? frequencyType,
    List<int>? daysOfWeek,
    DateTime? createdAt,
    bool? isArchived,
    String? category,
    String? iconName,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      frequencyType: frequencyType ?? this.frequencyType,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      createdAt: createdAt ?? this.createdAt,
      isArchived: isArchived ?? this.isArchived,
      category: category ?? this.category,
      iconName: iconName ?? this.iconName,
    );
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    final daysString = map['days_of_week'] as String?;
    final days = (daysString == null || daysString.isEmpty)
        ? <int>[]
        : daysString.split(',').map((e) => int.tryParse(e) ?? 1).toList();

    return Habit(
      id: map['id'] as int?,
      name: map['name'] as String,
      color: map['color'] as int,
      frequencyType: map['frequency_type'] as String,
      daysOfWeek: days,
      createdAt: DateTime.parse(map['created_at'] as String),
      isArchived: (map['is_archived'] as int) == 1,
      category: (map['category'] as String?) ?? 'Other',
      iconName: (map['icon'] as String?) ?? 'check',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'frequency_type': frequencyType,
      'days_of_week': daysOfWeek.join(','),
      'created_at': createdAt.toIso8601String(),
      'is_archived': isArchived ? 1 : 0,
      'category': category,
      'icon': iconName,
    };
  }
}

class HabitLog {
  final int? id;
  final int habitId;
  final String date; // "YYYY-MM-DD"
  final bool isDone;
  final String? note; // NEW: daily note / journal

  HabitLog({
    this.id,
    required this.habitId,
    required this.date,
    required this.isDone,
    this.note,
  });

  HabitLog copyWith({
    int? id,
    int? habitId,
    String? date,
    bool? isDone,
    String? note,
  }) {
    return HabitLog(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      isDone: isDone ?? this.isDone,
      note: note ?? this.note,
    );
  }

  factory HabitLog.fromMap(Map<String, dynamic> map) {
    return HabitLog(
      id: map['id'] as int?,
      habitId: map['habit_id'] as int,
      date: map['date'] as String,
      isDone: (map['is_done'] as int) == 1,
      note: map['note'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habit_id': habitId,
      'date': date,
      'is_done': isDone ? 1 : 0,
      'note': note,
    };
  }
}

/// -------------------- DATABASE HELPER --------------------

class HabitDb {
  HabitDb._();
  static final HabitDb instance = HabitDb._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _openDb();
    return _db!;
  }

  Future<Database> _openDb() async {
    final dbPath = await getDatabasesPath();

    // NEW: change DB name so schema refresh ho jaye
    final path = p.join(dbPath, 'habit_tracker_v2.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE habits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            color INTEGER NOT NULL,
            frequency_type TEXT NOT NULL,
            days_of_week TEXT,
            created_at TEXT NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            category TEXT NOT NULL,
            icon TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE habit_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            habit_id INTEGER NOT NULL,
            date TEXT NOT NULL,
            is_done INTEGER NOT NULL,
            note TEXT,
            FOREIGN KEY (habit_id) REFERENCES habits (id) ON DELETE CASCADE
          )
        ''');
      },
    );
  }

  Future<int> insertHabit(Habit habit) async {
    final db = await database;
    return db.insert('habits', habit.toMap());
  }

  Future<List<Habit>> getActiveHabits() async {
    final db = await database;
    final result = await db.query(
      'habits',
      where: 'is_archived = ?',
      whereArgs: [0],
      orderBy: 'created_at DESC',
    );
    return result.map((e) => Habit.fromMap(e)).toList();
  }

  Future<int> updateHabit(Habit habit) async {
    final db = await database;
    return db.update(
      'habits',
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  Future<int> deleteHabit(int id) async {
    final db = await database;
    return db.delete('habits', where: 'id = ?', whereArgs: [id]);
  }

  Future<HabitLog?> getLogForDate(int habitId, String date) async {
    final db = await database;
    final result = await db.query(
      'habit_logs',
      where: 'habit_id = ? AND date = ?',
      whereArgs: [habitId, date],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return HabitLog.fromMap(result.first);
  }

  Future<void> toggleHabitForDate(int habitId, String date) async {
    final db = await database;
    final existing = await getLogForDate(habitId, date);
    if (existing == null) {
      await db.insert(
        'habit_logs',
        HabitLog(habitId: habitId, date: date, isDone: true).toMap(),
      );
    } else {
      await db.update(
        'habit_logs',
        existing.copyWith(isDone: !existing.isDone).toMap(),
        where: 'id = ?',
        whereArgs: [existing.id],
      );
    }
  }

  Future<List<HabitLog>> getLogsForHabit(int habitId) async {
    final db = await database;
    final result = await db.query(
      'habit_logs',
      where: 'habit_id = ?',
      whereArgs: [habitId],
      orderBy: 'date ASC',
    );
    return result.map((e) => HabitLog.fromMap(e)).toList();
  }

  Future<int> getCompletedCountInRange(String startDate, String endDate) async {
    final db = await database;
    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) as cnt
      FROM habit_logs
      WHERE is_done = 1
        AND date BETWEEN ? AND ?
      ''',
      [startDate, endDate],
    );
    final map = result.first;
    final value = map['cnt'];
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  /// NEW: get or set note per date
  Future<String?> getNoteForDate(int habitId, String date) async {
    final log = await getLogForDate(habitId, date);
    return log?.note;
  }

  Future<void> setNoteForDate(int habitId, String date, String note) async {
    final db = await database;
    final existing = await getLogForDate(habitId, date);
    if (existing == null) {
      await db.insert(
        'habit_logs',
        HabitLog(
          habitId: habitId,
          date: date,
          isDone: false,
          note: note,
        ).toMap(),
      );
    } else {
      await db.update(
        'habit_logs',
        existing.copyWith(note: note).toMap(),
        where: 'id = ?',
        whereArgs: [existing.id],
      );
    }
  }
}

/// -------------------- DATE UTILS --------------------

class HabitDateUtils {
  static String dateToString(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  static DateTime dateFromString(String s) {
    final parts = s.split('-');
    if (parts.length != 3) return DateTime.now();
    final y = int.tryParse(parts[0]) ?? DateTime.now().year;
    final m = int.tryParse(parts[1]) ?? DateTime.now().month;
    final d = int.tryParse(parts[2]) ?? DateTime.now().day;
    return DateTime(y, m, d);
  }

  static DateTime startOfWeek(DateTime d) {
    return DateTime(d.year, d.month, d.day)
        .subtract(Duration(days: d.weekday - 1));
  }

  static DateTime endOfWeek(DateTime d) {
    final start = startOfWeek(d);
    return start.add(const Duration(days: 6));
  }

  static DateTime startOfMonth(DateTime d) {
    return DateTime(d.year, d.month, 1);
  }

  static DateTime endOfMonth(DateTime d) {
    final nextMonth = (d.month == 12)
        ? DateTime(d.year + 1, 1, 1)
        : DateTime(d.year, d.month + 1, 1);
    return nextMonth.subtract(const Duration(days: 1));
  }
}

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final root = await getDatabasesPath();
    _db = await openDatabase(
      p.join(root, 'vtools.db'),
      version: 1,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE study_tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        subject TEXT NOT NULL DEFAULT '',
        due_at TEXT,
        is_done INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )''');
        await db.execute('''CREATE TABLE calculator_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        expression TEXT NOT NULL,
        result TEXT NOT NULL,
        created_at TEXT NOT NULL
      )''');
        await db.execute('CREATE INDEX idx_tasks_done ON study_tasks(is_done)');
      },
    );
    return _db!;
  }

  Future<List<Map<String, Object?>>> tasks() async => (await database).query(
    'study_tasks',
    orderBy: 'is_done ASC, created_at DESC',
  );

  Future<int> addTask(String title, String subject, DateTime? due) async {
    final clean = title.trim();
    if (clean.isEmpty) throw ArgumentError('A task title is required.');
    return (await database).insert('study_tasks', {
      'title': clean,
      'subject': subject.trim(),
      'due_at': due?.toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> setTaskDone(int id, bool done) async => (await database).update(
    'study_tasks',
    {'is_done': done ? 1 : 0},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<Map<String, Object?>?> deleteTask(int id) async {
    final db = await database;
    final rows = await db.query(
      'study_tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return null;
    await db.delete('study_tasks', where: 'id = ?', whereArgs: [id]);
    return rows.first;
  }

  Future<void> restoreTask(Map<String, Object?> row) async {
    final db = await database;
    await db.insert(
      'study_tasks',
      row,
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> saveCalculation(String expression, String result) async =>
      (await database).insert('calculator_history', {
        'expression': expression,
        'result': result,
        'created_at': DateTime.now().toIso8601String(),
      });

  Future<List<Map<String, Object?>>> history() async => (await database).query(
    'calculator_history',
    orderBy: 'id DESC',
    limit: 50,
  );

  Future<void> clearHistory() async =>
      (await database).delete('calculator_history');
}

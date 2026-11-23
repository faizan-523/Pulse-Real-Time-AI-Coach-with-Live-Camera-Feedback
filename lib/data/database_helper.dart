
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'pulse_database.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE workout_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            exercise_name TEXT NOT NULL,
            duration TEXT NOT NULL,
            reps INTEGER NOT NULL,
            completed_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<int> saveWorkout({
    required String exerciseName,
    required String duration,
    required int reps,
  }) async {
    final db = await database;

    return await db.insert(
      'workout_history',
      {
        'exercise_name': exerciseName,
        'duration': duration,
        'reps': reps,
        'completed_at': DateTime.now().toIso8601String(),
      },
    );
  }

  Future<List<Map<String, dynamic>>> getWorkoutHistory() async {
    final db = await database;

    return await db.query(
      'workout_history',
      orderBy: 'completed_at DESC',
    );
  }

  Future<int> deleteWorkout(int id) async {
    final db = await database;

    return await db.delete(
      'workout_history',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearHistory() async {
    final db = await database;
    await db.delete('workout_history');
  }
}

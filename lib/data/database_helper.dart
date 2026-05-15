import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

import '../models/interception_event.dart';
import '../models/daily_stats.dart';

/// Manages the SQLite database for interception events and daily stats.
/// On web (kIsWeb), all methods return empty/default data as sqflite
/// is not supported in the browser.
class DatabaseHelper {
  static const _dbName = 'mindful_pause.db';
  static const _dbVersion = 1;
  static const _tableEvents = 'interception_events';

  Database? _db;

  /// Opens (or creates) the database.
  Future<Database> get database async {
    _db ??= await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableEvents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        packageName TEXT NOT NULL,
        appDisplayName TEXT NOT NULL,
        timestamp INTEGER NOT NULL,
        intentReason TEXT,
        wasResisted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Index for fast date-range queries
    await db.execute('''
      CREATE INDEX idx_events_timestamp ON $_tableEvents (timestamp)
    ''');
  }

  // ---------------------------------------------------------------------------
  // Insert
  // ---------------------------------------------------------------------------

  /// Records a new interception event.
  Future<int> insertEvent(InterceptionEvent event) async {
    if (kIsWeb) return 0;
    final db = await database;
    return db.insert(_tableEvents, event.toMap());
  }

  // ---------------------------------------------------------------------------
  // Today's Stats
  // ---------------------------------------------------------------------------

  /// Returns aggregated stats for a given date (defaults to today).
  Future<DailyStats> getStatsForDate([DateTime? date]) async {
    if (kIsWeb) return DailyStats(date: date ?? DateTime.now());
    final db = await database;
    date ??= DateTime.now();
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final rows = await db.query(
      _tableEvents,
      where: 'timestamp >= ? AND timestamp < ?',
      whereArgs: [
        startOfDay.millisecondsSinceEpoch,
        endOfDay.millisecondsSinceEpoch,
      ],
    );

    if (rows.isEmpty) {
      return DailyStats(date: startOfDay);
    }

    int resisted = 0;
    int proceeded = 0;
    final intentBreakdown = <String, int>{};
    final perAppCounts = <String, int>{};
    final hourCounts = <int, int>{};

    for (final row in rows) {
      final event = InterceptionEvent.fromMap(row);
      if (event.wasResisted) {
        resisted++;
      } else {
        proceeded++;
        if (event.intentReason != null) {
          intentBreakdown[event.intentReason!] =
              (intentBreakdown[event.intentReason!] ?? 0) + 1;
        }
      }
      perAppCounts[event.appDisplayName] =
          (perAppCounts[event.appDisplayName] ?? 0) + 1;
      final hour = event.timestamp.hour;
      hourCounts[hour] = (hourCounts[hour] ?? 0) + 1;
    }

    // Find peak hour
    int peakHour = -1;
    int peakCount = 0;
    hourCounts.forEach((hour, count) {
      if (count > peakCount) {
        peakCount = count;
        peakHour = hour;
      }
    });

    return DailyStats(
      date: startOfDay,
      resistedCount: resisted,
      proceededCount: proceeded,
      intentBreakdown: intentBreakdown,
      perAppCounts: perAppCounts,
      peakHour: peakHour,
    );
  }

  // ---------------------------------------------------------------------------
  // Date Range Stats
  // ---------------------------------------------------------------------------

  /// Returns aggregated stats for a specific date range [start, end).
  Future<DailyStats> getStatsForDateRange(DateTime start, DateTime end) async {
    if (kIsWeb) return DailyStats(date: start);
    final db = await database;

    final rows = await db.query(
      _tableEvents,
      where: 'timestamp >= ? AND timestamp < ?',
      whereArgs: [
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
    );

    if (rows.isEmpty) {
      return DailyStats(date: start);
    }

    int resisted = 0;
    int proceeded = 0;
    final intentBreakdown = <String, int>{};
    final perAppCounts = <String, int>{};
    final hourCounts = <int, int>{};

    for (final row in rows) {
      final event = InterceptionEvent.fromMap(row);
      if (event.wasResisted) {
        resisted++;
      } else {
        proceeded++;
        if (event.intentReason != null) {
          intentBreakdown[event.intentReason!] =
              (intentBreakdown[event.intentReason!] ?? 0) + 1;
        }
      }
      perAppCounts[event.appDisplayName] =
          (perAppCounts[event.appDisplayName] ?? 0) + 1;
      final hour = event.timestamp.hour;
      hourCounts[hour] = (hourCounts[hour] ?? 0) + 1;
    }

    // Find peak hour
    int peakHour = -1;
    int peakCount = 0;
    hourCounts.forEach((hour, count) {
      if (count > peakCount) {
        peakCount = count;
        peakHour = hour;
      }
    });

    return DailyStats(
      date: start,
      resistedCount: resisted,
      proceededCount: proceeded,
      intentBreakdown: intentBreakdown,
      perAppCounts: perAppCounts,
      peakHour: peakHour,
    );
  }

  /// Returns aggregated stats for the past [days] days (including today).
  /// If days=1, it's just today. If days=7, it's today + 6 previous days.
  Future<DailyStats> getStatsForPastDays(int days) async {
    final today = DateTime.now();
    final endOfDay = DateTime(today.year, today.month, today.day).add(const Duration(days: 1));
    final startOfDay = DateTime(today.year, today.month, today.day).subtract(Duration(days: days - 1));
    return getStatsForDateRange(startOfDay, endOfDay);
  }

  // ---------------------------------------------------------------------------
  // Weekly Stats (last 7 days)
  // ---------------------------------------------------------------------------

  /// Returns daily stats for the last [days] days (default 7).
  Future<List<DailyStats>> getWeeklyStats({int days = 7}) async {
    if (kIsWeb) {
      final today = DateTime.now();
      return List.generate(days, (i) => DailyStats(date: today.subtract(Duration(days: days - 1 - i))));
    }
    final today = DateTime.now();
    final stats = <DailyStats>[];
    for (int i = days - 1; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      stats.add(await getStatsForDate(date));
    }
    return stats;
  }

  // ---------------------------------------------------------------------------
  // Comparison
  // ---------------------------------------------------------------------------

  /// Returns the percentage change in total interceptions compared to the
  /// same period [days] ago. Positive = more interceptions (worse).
  Future<double?> getComparisonPercentage({int days = 7}) async {
    if (kIsWeb) return null;
    final today = DateTime.now();
    final thisWeekStart = today.subtract(Duration(days: days));
    final lastWeekStart = thisWeekStart.subtract(Duration(days: days));

    final thisWeek = await _countEventsInRange(thisWeekStart, today);
    final lastWeek = await _countEventsInRange(lastWeekStart, thisWeekStart);

    if (lastWeek == 0) return null; // No data to compare
    return ((thisWeek - lastWeek) / lastWeek) * 100;
  }

  Future<int> _countEventsInRange(DateTime start, DateTime end) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM $_tableEvents WHERE timestamp >= ? AND timestamp < ?',
      [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ---------------------------------------------------------------------------
  // Streaks
  // ---------------------------------------------------------------------------

  /// Returns the number of consecutive days (ending today or yesterday)
  /// where the user resisted at least once OR didn't open any restricted apps.
  Future<int> getMindfulDaysStreak({bool hasProtectedApps = false}) async {
    if (kIsWeb) return 0;
    final db = await database;
    final today = DateTime.now();
    int streak = 0;

    final firstEventResult = await db.rawQuery('SELECT MIN(timestamp) as minTs FROM $_tableEvents');
    final minTs = firstEventResult.first['minTs'] as int?;
    
    final firstEventDate = minTs != null 
        ? DateTime.fromMillisecondsSinceEpoch(minTs) 
        : DateTime(today.year, today.month, today.day);
    
    final startOfFirstEventDate = DateTime(firstEventDate.year, firstEventDate.month, firstEventDate.day);

    for (int i = 0; i < 365; i++) {
      final date = today.subtract(Duration(days: i));
      final startOfDay = DateTime(date.year, date.month, date.day);
      
      // Do not count days before the first recorded event (or today if no events)
      if (startOfDay.isBefore(startOfFirstEventDate)) {
        break;
      }

      final endOfDay = startOfDay.add(const Duration(days: 1));

      final result = await db.rawQuery(
        'SELECT '
        '  SUM(CASE WHEN wasResisted = 1 THEN 1 ELSE 0 END) as resistedCount, '
        '  COUNT(*) as totalCount '
        'FROM $_tableEvents '
        'WHERE timestamp >= ? AND timestamp < ?',
        [startOfDay.millisecondsSinceEpoch, endOfDay.millisecondsSinceEpoch],
      );
      
      final row = result.first;
      final resistedCount = (row['resistedCount'] as int?) ?? 0;
      final totalCount = (row['totalCount'] as int?) ?? 0;

      bool isMindfulDay = false;
      if (resistedCount > 0) {
        isMindfulDay = true; // Rule 1: Resisted at least once
      } else if (totalCount == 0 && hasProtectedApps) {
        isMindfulDay = true; // Rule 2: No restricted apps opened at all
      }

      if (isMindfulDay) {
        streak++;
      } else if (i == 0) {
        // Today has no resists yet — check if it's still early; don't break streak
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  /// Returns the highest single-day resistance count (all-time best).
  Future<int> getAllTimeBestResistCount() async {
    if (kIsWeb) return 0;
    final db = await database;
    final result = await db.rawQuery('''
      SELECT 
        date(timestamp/1000, 'unixepoch', 'localtime') as day,
        COUNT(*) as cnt
      FROM $_tableEvents
      WHERE wasResisted = 1
      GROUP BY day
      ORDER BY cnt DESC
      LIMIT 1
    ''');
    if (result.isEmpty) return 0;
    return result.first['cnt'] as int? ?? 0;
  }

  /// Returns today's resistance count.
  Future<int> getTodayResistCount() async {
    final stats = await getStatsForDate();
    return stats.resistedCount;
  }

  // ---------------------------------------------------------------------------
  // Cleanup
  // ---------------------------------------------------------------------------

  /// Closes the database.
  Future<void> close() async {
    final db = await database;
    await db.close();
    _db = null;
  }
}

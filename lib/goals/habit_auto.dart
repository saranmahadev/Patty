import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;

import '../data/database.dart';
import '../data/log_repository.dart';
import '../data/planner_repository.dart';
import '../domain/goals.dart' show logTypeFor;
import '../domain/habits.dart';

/// Marks a habit done for a day when the tracker it belongs to has a log that
/// day, so the ring changes by itself. It only ever adds a "done": it never
/// touches a day the person already marked, never undoes anything, and never
/// re-completes a habit the person undid during this session.
class HabitAutoComplete {
  HabitAutoComplete(
    this.db,
    this.repo,
    this.planner, {
    required this.today,
    this.debounce = const Duration(milliseconds: 150),
  });
  final AppDatabase db;
  final LogRepository repo;
  final PlannerRepository planner;
  final String Function() today;
  final Duration debounce;

  final _handled = <String>{}; // "habitId|day" completed or seen this session
  StreamSubscription<void>? _sub;
  Timer? _timer;

  /// Completes today's matching habits now and keeps doing so as logs change.
  void start() {
    _sub ??= db.tableUpdates(TableUpdateQuery.onTable(db.logs)).listen((_) {
      _timer?.cancel();
      _timer = Timer(
        debounce,
        () => syncDay(today()).catchError((Object _) => 0),
      );
    });
    syncDay(today()).catchError((Object _) => 0);
  }

  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    _sub = null;
  }

  /// Returns how many habits were marked done.
  Future<int> syncDay(String day) async {
    final logs = await repo.between(day, day);
    if (logs.isEmpty) return 0;
    final types = {for (final l in logs) l.type};
    var n = 0;
    for (final h in await planner.habits()) {
      if (day.compareTo(h.startDate) < 0) continue;
      if (!types.contains(logTypeFor(h.category))) continue;
      if (!_handled.add('${h.id}|$day')) continue;
      final rows = await planner.habitDays(h.id, from: day, to: day);
      if (rows.containsKey(day)) continue;
      await planner.setHabitDay(h.id, day, HabitState.done);
      n++;
    }
    return n;
  }
}

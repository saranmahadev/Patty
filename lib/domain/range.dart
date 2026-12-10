import 'log.dart';

/// The time filters every historical chart supports.
enum TimeFilter {
  d7('7 days'),
  d30('30 days'),
  d90('90 days'),
  m6('6 months'),
  y1('1 year'),
  all('All time'),
  custom('Custom');

  const TimeFilter(this.label);
  final String label;
}

/// An inclusive range of local days (`yyyy-MM-dd`).
class DayRange {
  const DayRange(this.from, this.to);
  final String from, to;

  int get length => parseDay(to).difference(parseDay(from)).inDays + 1;

  List<String> get days {
    final start = parseDay(from);
    return [
      for (var i = 0; i < length; i++) dayKey(start.add(Duration(days: i))),
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is DayRange && other.from == from && other.to == to;
  @override
  int get hashCode => Object.hash(from, to);
}

String addDays(String day, int n) =>
    dayKey(parseDay(day).add(Duration(days: n)));

/// Resolves a filter to a range ending [today]. [earliest] is the first day
/// with data (for All time); [custom] is used by [TimeFilter.custom].
DayRange rangeFor(
  TimeFilter f,
  String today, {
  String? earliest,
  DayRange? custom,
}) {
  switch (f) {
    case TimeFilter.d7:
      return DayRange(addDays(today, -6), today);
    case TimeFilter.d30:
      return DayRange(addDays(today, -29), today);
    case TimeFilter.d90:
      return DayRange(addDays(today, -89), today);
    case TimeFilter.m6:
      return DayRange(addDays(today, -181), today);
    case TimeFilter.y1:
      return DayRange(addDays(today, -364), today);
    case TimeFilter.all:
      return DayRange(earliest ?? today, today);
    case TimeFilter.custom:
      return custom ?? DayRange(addDays(today, -6), today);
  }
}

/// Monday of the week containing [day].
String weekStart(String day) {
  final d = parseDay(day);
  return dayKey(d.subtract(Duration(days: d.weekday - 1)));
}

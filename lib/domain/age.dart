import 'log.dart' show dayKey;

/// Whole years lived on [today] (both "yyyy-mm-dd"); null if [birth] is not
/// a valid date.
int? ageOn(String birth, String today) {
  final b = DateTime.tryParse(birth);
  final t = DateTime.tryParse(today);
  if (b == null || t == null) return null;
  var years = t.year - b.year;
  if (t.month < b.month || (t.month == b.month && t.day < b.day)) years--;
  return years < 0 ? null : years;
}

/// A real calendar day written yyyy-mm-dd, after 1899 and before [today].
bool validBirthDate(String s, String today) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return false;
  final d = DateTime.tryParse(s);
  if (d == null || dayKey(d) != s) return false;
  return s.compareTo(today) < 0 && d.year >= 1900;
}

/// First letter of a name for the avatar, or "?" when there is none.
String initialOf(String? name) {
  final t = name?.trim() ?? '';
  return t.isEmpty ? '?' : String.fromCharCode(t.runes.first).toUpperCase();
}

/// "Good morning" before 12, "Good afternoon" before 18, else "Good evening".
String greetingFor(int hour) => hour < 12
    ? 'Good morning'
    : hour < 18
    ? 'Good afternoon'
    : 'Good evening';

String cleanName(String raw) {
  final t = raw.trim();
  return t.length > 40 ? t.substring(0, 40).trim() : t;
}

/// Minimal RFC 4180 writer. Text that a spreadsheet could run as a formula
/// is prefixed with an apostrophe; numbers are never touched.
String csvCell(Object? v) {
  if (v == null) return '';
  if (v is num) return v.toString();
  var s = v.toString();
  if (s.isNotEmpty && '=+-@\t\r'.contains(s[0])) s = "'$s";
  if (s.contains(RegExp(r'[",\n\r]'))) {
    s = '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

String csvLine(Iterable<Object?> cells) => '${cells.map(csvCell).join(',')}\n';

String csvTable(List<String> header, Iterable<List<Object?>> rows) {
  final b = StringBuffer(csvLine(header));
  for (final r in rows) {
    b.write(csvLine(r));
  }
  return b.toString();
}

/// Guards a free-text CSV cell (notes, names, titles) against CSV/formula
/// injection: a cell opened in Excel/Sheets that starts with =, +, -, or @
/// is interpreted as a formula. Prefixing with a single quote forces it to
/// display as plain text while leaving normal values untouched.
String csvSafe(String value) {
  if (value.isEmpty) return value;
  const dangerous = ['=', '+', '-', '@'];
  if (dangerous.any((c) => value.startsWith(c))) return "'$value";
  return value;
}

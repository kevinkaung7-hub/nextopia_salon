// Small helpers so the models don't crash when the backend sends
// numbers as strings (MySQL DECIMAL often arrives as "350.00") or nulls.

int toInt(dynamic v, {int fallback = 0}) {
  if (v == null) return fallback;
  if (v is int) return v;
  if (v is double) return v.toInt();
  return int.tryParse(v.toString()) ?? fallback;
}

double toDouble(dynamic v, {double fallback = 0}) {
  if (v == null) return fallback;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  return double.tryParse(v.toString()) ?? fallback;
}

String toStr(dynamic v, {String fallback = ''}) {
  if (v == null) return fallback;
  return v.toString();
}

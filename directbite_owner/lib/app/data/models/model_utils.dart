List<String> asStringList(dynamic v) =>
    v == null ? <String>[] : (v as List).map((e) => e.toString()).toList();

int asInt(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? fallback;
}

double asDouble(dynamic v, [double fallback = 0]) {
  if (v == null) return fallback;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? fallback;
}

DateTime asDate(dynamic v) =>
    v == null ? DateTime.now() : (DateTime.tryParse(v.toString()) ?? DateTime.now());

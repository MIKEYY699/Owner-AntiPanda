import 'package:latlong2/latlong.dart';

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

DateTime asDate(dynamic v) => v == null
    ? DateTime.now()
    : (DateTime.tryParse(v.toString()) ?? DateTime.now());

/// A place on the map, or null when either half is missing.
LatLng? asPlace(Object? lat, Object? lng) =>
    lat is num && lng is num ? LatLng(lat.toDouble(), lng.toDouble()) : null;

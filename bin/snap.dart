import 'dart:math';
import 'package:collection/collection.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'preprocess.dart';

double haversineDistance(
  double lat1,
  double lon1,
  double lat2,
  double lon2
) {
  const R = 6371000;
  final dLat = _deg2rad(lat2 - lat1);
  final dLon = _deg2rad(lon2 - lon1);
  final a = sin(dLat/2) * sin(dLat/2) + cos(_deg2rad(lat1)) * cos(_deg2rad(lat2)) * sin(dLon / 2) * sin(dLon / 2);

  final c = 2 * atan2(sqrt(a), sqrt(1-a));
  return R * c;
}

double _deg2rad(double deg) => deg * pi /180;


Future<Map<String, dynamic>?> findNearestNode(
  double lat,
  double lon
) async {
  final db = await openDB();
  const delta = 0.01;
  final minLat = lat - delta;
  final maxLat = lat + delta;
  final minLon = lon - delta;
  final maxLon = lon + delta;

  final nodes = await db.rawQuery(
    'SELECT id, lat, lon FROM nodes '
    'WHERE lat BETWEEN ? AND ? '
    'AND lon BETWEEN ? AND ?',
    [minLat, maxLat, minLon, maxLon],
  );

  if (nodes.isEmpty) return null;
  Map<String, dynamic>? nearest;
  double minDist = double.infinity;

  for (final node in nodes) {
    final d = haversineDistance(
      lat,
      lon, 
      node['lat'] as double, 
      node['lon'] as double
    );
    if (d < minDist) {
      minDist = d;
      nearest = node;
    }
  }
  print(minDist);
  return nearest;
}
import 'dart:math';
import 'package:collection/collection.dart';
import 'package:latlong2/latlong.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'preprocess.dart';



double haversine(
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

final nodeCache = <int, Map<String, double>>{};
final graph = <int, List<Map<String, dynamic>>> {};

Future<void> loadGraph() async {
  final db = await openDB();

  final res = await db.rawQuery(
      'SELECT lat, lon, id FROM nodes');
  for (final node in res) {
    nodeCache[node['id'] as int] = {
      'lat': node['lat'] as double,
      'lon': node['lon'] as double
    }; 
  }

  final res2 = await db.rawQuery(
    '''
    SELECT to_id, dist, from_id
    FROM edges
    ''',
  );

  for (final e in res2) {
    final from = e['from_id'] as int;
    final to   = e['to_id'] as int;
    final dist = e['dist'] as double;

    graph.putIfAbsent(from, () => []);
    graph[from]!.add({
      'target': to as int,
      'weight': dist as double
    });
  }

}



Future<Map<String, double>> getNode(int id) async {
  return nodeCache[id]!;
}

Future<List<Map<String, dynamic>>> getEdge(int source) async {
  return graph[source]!;
}




Future<List<LatLng>> aStar(int start, int goal) async {
  final open = PriorityQueue<MapEntry<int, double>>(
      (a, b) => a.value.compareTo(b.value));
  final cameFrom = <int, int>{};
  final gScore = <int, double>{};

  gScore[start] = 0;

  final goalPos = await getNode(goal);
  final startPos = await getNode(start);

  open.add(MapEntry(
    start,
    haversine(startPos['lat']!, startPos['lon']!,
        goalPos['lat']!, goalPos['lon']!),
  ));

  while (open.isNotEmpty) {
    final current = open.removeFirst().key;

    if (current == goal) {
      final path = <LatLng>[];
      int c = current;
      while (cameFrom.containsKey(c)) {
        path.insert(0, LatLng(nodeCache[c]!['lat']!, nodeCache[c]!['lon']!));
        c = cameFrom[c]!;
      }
      path.insert(0, LatLng(nodeCache[start]!['lat']!, nodeCache[start]!['lon']!));
      return path;
    }

    final edges = await getEdge(current);

    for (final e in edges) {
      final next = e['target'] as int;
      final tentative = (gScore[current] ?? 1e18) +
          (e['weight'] as double);

      if (tentative < (gScore[next] ?? 1e18)) {
        cameFrom[next] = current;
        gScore[next] = tentative;

        final nextPos = await getNode(next);
        final fScore = tentative +
            haversine(nextPos['lat']!, nextPos['lon']!,
              goalPos['lat']!, goalPos['lon']!);

        open.add(MapEntry(next, fScore));
      }
      else continue;
    }
  }

  return [];
}

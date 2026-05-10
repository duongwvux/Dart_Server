import 'dart:io';
import 'dart:convert';

import 'aStar.dart';
import 'snap.dart';

Future<void> main() async {
  await loadGraph();

  final server = await HttpServer.bind('0.0.0.0', 8000);
  print("Routing server running at http://192.168.100.92:8000");

  await for (HttpRequest req in server) {
    if (req.method == 'POST' && req.uri.path == '/route') {
      try {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body);  

        final start = await findNearestNode(data['start'][0], data['start'][1]); // [lat, lon]
        final goal = await findNearestNode(data['goal'][0], data['goal'][1]);  // [lat, lon]

        print('Start: $start');

        if (start == null || goal == null) {
          req.response
            ..statusCode = 400
            ..write("Invalid start or goal")
            ..close();
          return;
        }


        final path = await aStar(start['id'] as int, goal['id'] as int);

        req.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({"path": path}))
          ..close();
      } catch (e) {
        req.response
          ..statusCode = 500
          ..write("Error: $e")
          ..close();
      }
    } else {
      req.response
        ..statusCode = 404
        ..write("Not Found")
        ..close();
    }
  }
}

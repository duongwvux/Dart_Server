import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Database> openDB() async {
  sqfliteFfiInit();
  final databaseFactory = databaseFactoryFfi;

  final dbPath = r'C:\BaiTap\server_routing\bin\data\hanoi_graph.db';

  final db = await databaseFactory.openDatabase(dbPath);

  return db;
}

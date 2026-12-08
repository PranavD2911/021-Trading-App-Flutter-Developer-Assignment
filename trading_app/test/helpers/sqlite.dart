import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trading_app/core/database/app_database.dart';

class TempDatabase {
  TempDatabase(this.directory, this.database);

  final Directory directory;
  final AppDatabase database;

  String get path => p.join(directory.path, 'test.db');
}

Future<TempDatabase> openTempDatabase() async {
  sqfliteFfiInit();
  final directory = await Directory.systemTemp.createTemp('trading_app_');
  final database = await AppDatabase.open(
    factory: databaseFactoryFfiNoIsolate,
    path: p.join(directory.path, 'test.db'),
  );
  return TempDatabase(directory, database);
}

Future<void> deleteTempDatabase(TempDatabase temp) async {
  await temp.database.close();
  if (temp.directory.existsSync()) {
    await temp.directory.delete(recursive: true);
  }
}

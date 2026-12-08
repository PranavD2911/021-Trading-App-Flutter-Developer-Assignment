import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trading_app/core/constants/trading_constants.dart';

/// Opens the app database. Desktop hosts use FFI because the sqflite plugin
/// targets Android and iOS. Mobile keeps that plugin.
Future<DatabaseFactory> resolveDatabaseFactory() async {
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    return databaseFactoryFfiNoIsolate;
  }
  return databaseFactory;
}

Future<String> defaultDatabasePath(DatabaseFactory factory) async {
  if (Platform.isAndroid || Platform.isIOS) {
    return p.join(await factory.getDatabasesPath(), 'trading_app.db');
  }
  final directory = Directory(
    p.join(Directory.current.path, '.dart_tool', 'trading_app'),
  );
  await directory.create(recursive: true);
  return p.join(directory.path, 'trading_app.db');
}

class AppDatabase {
  AppDatabase._(this._database);

  static const int schemaVersion = 1;

  final Database _database;

  Database get database => _database;

  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
    }
    final resolvedFactory = factory ?? await resolveDatabaseFactory();
    final resolvedPath = path ?? await defaultDatabasePath(resolvedFactory);
    final database = await resolvedFactory.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: _enableForeignKeys,
        onOpen: _enableForeignKeys,
        onCreate: (db, version) async {
          await _createSchema(db);
          await _seed(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          throw StateError(
            'No migration is defined from schema $oldVersion to $newVersion.',
          );
        },
      ),
    );
    return AppDatabase._(database);
  }

  Future<void> close() => _database.close();

  static Future<void> _enableForeignKeys(Database db) {
    return db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE watchlists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE watchlist_items (
        watchlist_id TEXT NOT NULL,
        symbol TEXT NOT NULL,
        position INTEGER NOT NULL CHECK (position >= 0),
        PRIMARY KEY (watchlist_id, symbol),
        FOREIGN KEY (watchlist_id) REFERENCES watchlists(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_watchlist_items_order
      ON watchlist_items (watchlist_id, position)
    ''');
    await db.execute('''
      CREATE TABLE wallet (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        cash_paise INTEGER NOT NULL CHECK (cash_paise >= 0)
      )
    ''');
    await db.execute('''
      CREATE TABLE holdings (
        symbol TEXT PRIMARY KEY,
        qty INTEGER NOT NULL CHECK (qty > 0),
        cost_basis_paise INTEGER NOT NULL CHECK (cost_basis_paise >= 0)
      )
    ''');
    await db.execute('''
      CREATE TABLE orders (
        id TEXT PRIMARY KEY,
        side TEXT NOT NULL CHECK (side IN ('buy', 'sell')),
        symbol TEXT NOT NULL,
        qty INTEGER NOT NULL CHECK (qty > 0),
        fill_price_paise INTEGER NOT NULL CHECK (fill_price_paise > 0),
        total_paise INTEGER NOT NULL CHECK (total_paise > 0),
        timestamp_ms INTEGER NOT NULL,
        resulting_cash_paise INTEGER NOT NULL CHECK (resulting_cash_paise >= 0),
        seq INTEGER NOT NULL UNIQUE
      )
    ''');
    await db.execute('''
      CREATE TABLE preferences (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _seed(Database db) async {
    await db.insert('wallet', {'id': 1, 'cash_paise': initialCashPaise});
    await db.insert('watchlists', {
      'id': defaultWatchlistId,
      'name': defaultWatchlistName,
    });
    await db.insert('preferences', {
      'key': preferenceActiveWatchlist,
      'value': defaultWatchlistId,
    });
  }
}

import 'package:sqflite/sqflite.dart';
import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/database/app_database.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';

class StoredWatchlists {
  const StoredWatchlists({required this.lists, required this.activeId});

  final List<Watchlist> lists;
  final String? activeId;
}

abstract interface class WatchlistLocalDataSource {
  Future<StoredWatchlists> load();

  Future<void> insertWatchlist({
    required String id,
    required String name,
    required String activeId,
  });

  Future<void> rename(String id, String name);

  Future<void> deleteWatchlist({required String id, required String? activeId});

  Future<void> setActive(String? activeId);

  Future<void> replaceSymbols(String watchlistId, List<String> symbols);
}

class SqliteWatchlistDataSource implements WatchlistLocalDataSource {
  SqliteWatchlistDataSource(this._database);

  final AppDatabase _database;

  Database get _db => _database.database;

  @override
  Future<StoredWatchlists> load() async {
    final listRows = await _db.query('watchlists', orderBy: 'rowid ASC');
    final itemRows = await _db.query(
      'watchlist_items',
      orderBy: 'position ASC, symbol ASC',
    );
    final preferenceRows = await _db.query(
      'preferences',
      where: 'key = ?',
      whereArgs: [preferenceActiveWatchlist],
    );
    final symbolsByList = <String, List<String>>{};
    for (final row in itemRows) {
      final id = row['watchlist_id']! as String;
      final symbol = row['symbol']! as String;
      if (!StockUniverse.contains(symbol)) {
        continue;
      }
      symbolsByList.putIfAbsent(id, () => <String>[]).add(symbol);
    }
    final lists = <Watchlist>[
      for (final row in listRows)
        Watchlist(
          id: row['id']! as String,
          name: row['name']! as String,
          symbols: List<String>.unmodifiable(
            symbolsByList[row['id'] as String] ?? const <String>[],
          ),
        ),
    ];
    final activeId = preferenceRows.isEmpty
        ? null
        : preferenceRows.first['value'] as String?;
    return StoredWatchlists(
      lists: List<Watchlist>.unmodifiable(lists),
      activeId: activeId,
    );
  }

  @override
  Future<void> insertWatchlist({
    required String id,
    required String name,
    required String activeId,
  }) {
    return _db.transaction((txn) async {
      await txn.insert('watchlists', {'id': id, 'name': name});
      await _writeActive(txn, activeId);
    });
  }

  @override
  Future<void> rename(String id, String name) async {
    await _db.update(
      'watchlists',
      {'name': name},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> deleteWatchlist({
    required String id,
    required String? activeId,
  }) {
    return _db.transaction((txn) async {
      await txn.delete('watchlists', where: 'id = ?', whereArgs: [id]);
      await _writeActive(txn, activeId);
    });
  }

  @override
  Future<void> setActive(String? activeId) {
    return _db.transaction((txn) => _writeActive(txn, activeId));
  }

  @override
  Future<void> replaceSymbols(String watchlistId, List<String> symbols) {
    return _db.transaction((txn) async {
      await txn.delete(
        'watchlist_items',
        where: 'watchlist_id = ?',
        whereArgs: [watchlistId],
      );
      for (var index = 0; index < symbols.length; index++) {
        await txn.insert('watchlist_items', {
          'watchlist_id': watchlistId,
          'symbol': symbols[index],
          'position': index,
        });
      }
    });
  }

  Future<void> _writeActive(Transaction txn, String? activeId) async {
    if (activeId == null) {
      await txn.delete(
        'preferences',
        where: 'key = ?',
        whereArgs: [preferenceActiveWatchlist],
      );
      return;
    }
    await txn.insert('preferences', {
      'key': preferenceActiveWatchlist,
      'value': activeId,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

import 'package:sqflite/sqflite.dart';
import 'package:trading_app/core/database/app_database.dart';
import 'package:trading_app/features/trading/data/datasources/account_local_data_source.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order_record.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';

class SqliteAccountDataSource implements AccountLocalDataSource {
  SqliteAccountDataSource(this._database);

  final AppDatabase _database;

  Database get database => _database.database;

  @override
  Future<AccountSnapshot> load() async {
    final walletRows = await database.query('wallet', where: 'id = 1');
    if (walletRows.isEmpty) {
      throw StateError('Wallet row is missing. The database was not reseeded.');
    }
    final holdingRows = await database.query('holdings', orderBy: 'symbol ASC');
    final orderRows = await database.query('orders', orderBy: 'seq DESC');
    final holdings = <String, Holding>{
      for (final row in holdingRows)
        row['symbol']! as String: Holding(
          symbol: row['symbol']! as String,
          quantity: row['qty']! as int,
          costBasisPaise: row['cost_basis_paise']! as int,
        ),
    };
    return AccountSnapshot(
      cashPaise: walletRows.first['cash_paise']! as int,
      holdings: Map.unmodifiable(holdings),
      orders: List.unmodifiable(orderRows.map(_orderFromRow)),
      revision: 0,
    );
  }

  @override
  Future<void> commitTrade({
    required int cashPaise,
    required Holding? upsert,
    required String? deleteSymbol,
    required OrderRecord order,
  }) {
    return database.transaction((txn) async {
      await applyTrade(
        txn,
        cashPaise: cashPaise,
        upsert: upsert,
        deleteSymbol: deleteSymbol,
        order: order,
      );
    });
  }

  /// Statements that make up one fill. Tests reuse this inside a transaction
  /// that they deliberately abort.
  Future<void> applyTrade(
    Transaction txn, {
    required int cashPaise,
    required Holding? upsert,
    required String? deleteSymbol,
    required OrderRecord order,
  }) async {
    final updated = await txn.update('wallet', {
      'cash_paise': cashPaise,
    }, where: 'id = 1');
    if (updated != 1) {
      throw StateError('Wallet update did not match the singleton row');
    }
    if (deleteSymbol != null) {
      await txn.delete(
        'holdings',
        where: 'symbol = ?',
        whereArgs: [deleteSymbol],
      );
    }
    if (upsert != null) {
      await txn.insert('holdings', {
        'symbol': upsert.symbol,
        'qty': upsert.quantity,
        'cost_basis_paise': upsert.costBasisPaise,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    try {
      await txn.insert('orders', {
        'id': order.id,
        'side': order.side.storageValue,
        'symbol': order.symbol,
        'qty': order.quantity,
        'fill_price_paise': order.fillPricePaise,
        'total_paise': order.totalPaise,
        'timestamp_ms': order.executedAt.millisecondsSinceEpoch,
        'resulting_cash_paise': order.resultingCashPaise,
        'seq': order.seq,
      });
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw DuplicateOrderException(order.id);
      }
      rethrow;
    }
  }

  @override
  Future<OrderRecord?> findOrder(String id) async {
    final rows = await database.query(
      'orders',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _orderFromRow(rows.first);
  }

  OrderRecord _orderFromRow(Map<String, Object?> row) {
    return OrderRecord(
      id: row['id']! as String,
      symbol: row['symbol']! as String,
      side: OrderSideLabel.parse(row['side']! as String),
      quantity: row['qty']! as int,
      fillPricePaise: row['fill_price_paise']! as int,
      totalPaise: row['total_paise']! as int,
      executedAt: DateTime.fromMillisecondsSinceEpoch(
        row['timestamp_ms']! as int,
      ),
      resultingCashPaise: row['resulting_cash_paise']! as int,
      seq: row['seq']! as int,
    );
  }
}

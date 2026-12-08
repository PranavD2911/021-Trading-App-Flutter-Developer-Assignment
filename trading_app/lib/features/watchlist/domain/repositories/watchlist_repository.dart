import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';

abstract interface class WatchlistRepository {
  WatchlistBoard get current;
  Stream<WatchlistBoard> watch();

  Future<Result<void>> create(String rawName);
  Future<Result<void>> rename(String id, String rawName);
  Future<Result<void>> delete(String id);
  Future<Result<void>> select(String id);
  Future<Result<void>> addSymbol(String id, String symbol);
  Future<Result<void>> removeSymbol(String id, String symbol);
  Future<Result<void>> reorder({
    required String id,
    required int oldIndex,
    required int newIndex,
  });

  Future<void> dispose();
}

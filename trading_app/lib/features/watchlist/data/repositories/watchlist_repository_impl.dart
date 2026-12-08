import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/core/errors/app_failure.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/core/util/id_factory.dart';
import 'package:trading_app/core/util/mutex.dart';
import 'package:trading_app/core/util/value_stream.dart';
import 'package:trading_app/features/watchlist/data/datasources/sqlite_watchlist_data_source.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/services/watchlist_name_policy.dart';

class WatchlistRepositoryImpl implements WatchlistRepository {
  WatchlistRepositoryImpl._(this._local, this._ids);

  final WatchlistLocalDataSource _local;
  final IdFactory _ids;
  final Mutex _mutex = Mutex();
  late final ValueStream<WatchlistBoard> _boards;

  static Future<WatchlistRepositoryImpl> open({
    required WatchlistLocalDataSource local,
    required IdFactory ids,
  }) async {
    final repository = WatchlistRepositoryImpl._(local, ids);
    await repository._load();
    return repository;
  }

  Future<void> _load() async {
    final stored = await _local.load();
    var activeId = stored.activeId;
    final known = stored.lists.any((list) => list.id == activeId);
    if (!known) {
      activeId = stored.lists.isEmpty ? null : stored.lists.first.id;
      if (activeId != stored.activeId) {
        await _local.setActive(activeId);
      }
    }
    _boards = ValueStream(
      WatchlistBoard(
        lists: List<Watchlist>.unmodifiable(stored.lists),
        activeId: activeId,
      ),
    );
  }

  @override
  WatchlistBoard get current => _boards.value;

  @override
  Stream<WatchlistBoard> watch() => _boards.watch();

  @override
  Future<Result<void>> create(String rawName) {
    return _guard(() async {
      final name = _nameResult(rawName);
      if (name is Err<String>) {
        return Err(name.failure);
      }
      final resolved = (name as Success<String>).value;
      final id = _ids.next('wl');
      final list = Watchlist(id: id, name: resolved, symbols: const []);
      await _local.insertWatchlist(id: id, name: resolved, activeId: id);
      _publish(
        WatchlistBoard(
          lists: List<Watchlist>.unmodifiable([...current.lists, list]),
          activeId: id,
        ),
      );
      return const Success(null);
    });
  }

  @override
  Future<Result<void>> rename(String id, String rawName) {
    return _guard(() async {
      final list = _find(id);
      if (list == null) {
        return const Err(NotFoundFailure('Watchlist not found'));
      }
      final name = _nameResult(rawName, exceptId: id);
      if (name is Err<String>) {
        return Err(name.failure);
      }
      final resolved = (name as Success<String>).value;
      if (resolved == list.name) {
        return const Success(null);
      }
      await _local.rename(id, resolved);
      _publish(_replace(list.copyWith(name: resolved)));
      return const Success(null);
    });
  }

  @override
  Future<Result<void>> delete(String id) {
    return _guard(() async {
      final list = _find(id);
      if (list == null) {
        return const Err(NotFoundFailure('Watchlist not found'));
      }
      final remaining = [
        for (final item in current.lists)
          if (item.id != id) item,
      ];
      final String? activeId;
      if (current.activeId != id) {
        activeId = current.activeId;
      } else if (remaining.isEmpty) {
        activeId = null;
      } else {
        activeId = remaining.first.id;
      }
      await _local.deleteWatchlist(id: id, activeId: activeId);
      _publish(
        WatchlistBoard(
          lists: List<Watchlist>.unmodifiable(remaining),
          activeId: activeId,
        ),
      );
      return const Success(null);
    });
  }

  @override
  Future<Result<void>> select(String id) {
    return _guard(() async {
      if (_find(id) == null) {
        return const Err(NotFoundFailure('Watchlist not found'));
      }
      if (current.activeId == id) {
        return const Success(null);
      }
      await _local.setActive(id);
      _publish(current.withActive(id));
      return const Success(null);
    });
  }

  @override
  Future<Result<void>> addSymbol(String id, String symbol) {
    return _guard(() async {
      final list = _find(id);
      if (list == null) {
        return const Err(NotFoundFailure('Watchlist not found'));
      }
      if (!StockUniverse.contains(symbol)) {
        return const Err(ValidationFailure('Unknown stock'));
      }
      if (list.symbols.contains(symbol)) {
        return const Err(
          ValidationFailure('This stock is already in the watchlist'),
        );
      }
      final symbols = List<String>.unmodifiable([...list.symbols, symbol]);
      await _local.replaceSymbols(id, symbols);
      _publish(_replace(list.copyWith(symbols: symbols)));
      return const Success(null);
    });
  }

  @override
  Future<Result<void>> removeSymbol(String id, String symbol) {
    return _guard(() async {
      final list = _find(id);
      if (list == null) {
        return const Err(NotFoundFailure('Watchlist not found'));
      }
      if (!list.symbols.contains(symbol)) {
        return const Success(null);
      }
      final symbols = List<String>.unmodifiable([
        for (final item in list.symbols)
          if (item != symbol) item,
      ]);
      await _local.replaceSymbols(id, symbols);
      _publish(_replace(list.copyWith(symbols: symbols)));
      return const Success(null);
    });
  }

  @override
  Future<Result<void>> reorder({
    required String id,
    required int oldIndex,
    required int newIndex,
  }) {
    return _guard(() async {
      final list = _find(id);
      if (list == null) {
        return const Err(NotFoundFailure('Watchlist not found'));
      }
      if (oldIndex < 0 ||
          newIndex < 0 ||
          oldIndex >= list.symbols.length ||
          newIndex >= list.symbols.length) {
        return const Err(ValidationFailure('Invalid position'));
      }
      if (oldIndex == newIndex) {
        return const Success(null);
      }
      final symbols = [...list.symbols];
      final moved = symbols.removeAt(oldIndex);
      symbols.insert(newIndex, moved);
      final frozen = List<String>.unmodifiable(symbols);
      await _local.replaceSymbols(id, frozen);
      _publish(_replace(list.copyWith(symbols: frozen)));
      return const Success(null);
    });
  }

  Result<String> _nameResult(String raw, {String? exceptId}) {
    return normalizeWatchlistName(
      raw,
      existing: current.lists,
      exceptId: exceptId,
    );
  }

  Watchlist? _find(String id) {
    for (final list in current.lists) {
      if (list.id == id) {
        return list;
      }
    }
    return null;
  }

  WatchlistBoard _replace(Watchlist updated) {
    return WatchlistBoard(
      lists: List<Watchlist>.unmodifiable([
        for (final list in current.lists)
          if (list.id == updated.id) updated else list,
      ]),
      activeId: current.activeId,
    );
  }

  void _publish(WatchlistBoard board) {
    _boards.value = board;
  }

  Future<Result<void>> _guard(Future<Result<void>> Function() action) {
    return _mutex.synchronized(() async {
      try {
        return await action();
      } catch (error) {
        return Err(
          StorageFailure(
            'Could not update the watchlist. Please retry. $error',
          ),
        );
      }
    });
  }

  @override
  Future<void> dispose() async {
    _boards.close();
  }
}

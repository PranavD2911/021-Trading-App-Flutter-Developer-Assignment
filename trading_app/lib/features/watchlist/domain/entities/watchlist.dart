import 'package:equatable/equatable.dart';

class Watchlist extends Equatable {
  const Watchlist({
    required this.id,
    required this.name,
    required this.symbols,
  });

  final String id;
  final String name;
  final List<String> symbols;

  Watchlist copyWith({String? name, List<String>? symbols}) {
    return Watchlist(
      id: id,
      name: name ?? this.name,
      symbols: symbols ?? this.symbols,
    );
  }

  @override
  List<Object?> get props => [id, name, symbols];
}

class WatchlistBoard extends Equatable {
  const WatchlistBoard({required this.lists, required this.activeId});

  final List<Watchlist> lists;
  final String? activeId;

  static const empty = WatchlistBoard(lists: <Watchlist>[], activeId: null);

  Watchlist? get active {
    for (final list in lists) {
      if (list.id == activeId) {
        return list;
      }
    }
    return null;
  }

  WatchlistBoard copyWith({List<Watchlist>? lists, String? activeId}) {
    return WatchlistBoard(
      lists: lists ?? this.lists,
      activeId: activeId ?? this.activeId,
    );
  }

  WatchlistBoard withActive(String? activeId) {
    return WatchlistBoard(lists: lists, activeId: activeId);
  }

  @override
  List<Object?> get props => [lists, activeId];
}

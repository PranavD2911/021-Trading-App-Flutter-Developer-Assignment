import 'package:equatable/equatable.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';

sealed class WatchlistEvent extends Equatable {
  const WatchlistEvent();

  @override
  List<Object?> get props => const [];
}

final class WatchlistBoardReceived extends WatchlistEvent {
  const WatchlistBoardReceived(this.board);

  final WatchlistBoard board;

  @override
  List<Object?> get props => [board];
}

final class WatchlistCreateRequested extends WatchlistEvent {
  const WatchlistCreateRequested(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

final class WatchlistRenameRequested extends WatchlistEvent {
  const WatchlistRenameRequested(this.id, this.name);

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

final class WatchlistDeleteRequested extends WatchlistEvent {
  const WatchlistDeleteRequested(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

final class WatchlistSelectRequested extends WatchlistEvent {
  const WatchlistSelectRequested(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

final class WatchlistAddSymbolRequested extends WatchlistEvent {
  const WatchlistAddSymbolRequested(this.id, this.symbol);

  final String id;
  final String symbol;

  @override
  List<Object?> get props => [id, symbol];
}

final class WatchlistRemoveSymbolRequested extends WatchlistEvent {
  const WatchlistRemoveSymbolRequested(this.id, this.symbol);

  final String id;
  final String symbol;

  @override
  List<Object?> get props => [id, symbol];
}

final class WatchlistReorderRequested extends WatchlistEvent {
  const WatchlistReorderRequested({
    required this.id,
    required this.oldIndex,
    required this.newIndex,
  });

  final String id;
  final int oldIndex;
  final int newIndex;

  @override
  List<Object?> get props => [id, oldIndex, newIndex];
}

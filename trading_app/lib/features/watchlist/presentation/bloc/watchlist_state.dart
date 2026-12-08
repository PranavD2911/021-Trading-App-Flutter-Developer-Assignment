import 'package:equatable/equatable.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';

class WatchlistState extends Equatable {
  const WatchlistState({
    required this.lists,
    required this.activeId,
    required this.actionMessage,
    required this.actionNonce,
  });

  final List<Watchlist> lists;
  final String? activeId;
  final String? actionMessage;
  final int actionNonce;

  Watchlist? get active {
    for (final list in lists) {
      if (list.id == activeId) {
        return list;
      }
    }
    return null;
  }

  factory WatchlistState.fromBoard(WatchlistBoard board) {
    return WatchlistState(
      lists: board.lists,
      activeId: board.activeId,
      actionMessage: null,
      actionNonce: 0,
    );
  }

  WatchlistState copyWith({
    List<Watchlist>? lists,
    String? activeId,
    bool keepActive = true,
    String? actionMessage,
    bool clearAction = false,
    int? actionNonce,
  }) {
    return WatchlistState(
      lists: lists ?? this.lists,
      activeId: keepActive ? (activeId ?? this.activeId) : activeId,
      actionMessage: clearAction ? null : (actionMessage ?? this.actionMessage),
      actionNonce: actionNonce ?? this.actionNonce,
    );
  }

  @override
  List<Object?> get props => [lists, activeId, actionMessage, actionNonce];
}

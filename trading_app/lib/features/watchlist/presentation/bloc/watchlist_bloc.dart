import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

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

class WatchlistBloc extends Bloc<WatchlistEvent, WatchlistState> {
  WatchlistBloc(this._repository)
    : super(WatchlistState.fromBoard(_repository.current)) {
    on<WatchlistBoardReceived>(_onBoard, transformer: sequential());
    on<WatchlistCreateRequested>(_onCreate, transformer: sequential());
    on<WatchlistRenameRequested>(_onRename, transformer: sequential());
    on<WatchlistDeleteRequested>(_onDelete, transformer: sequential());
    on<WatchlistSelectRequested>(_onSelect, transformer: sequential());
    on<WatchlistAddSymbolRequested>(_onAdd, transformer: sequential());
    on<WatchlistRemoveSymbolRequested>(_onRemove, transformer: sequential());
    on<WatchlistReorderRequested>(_onReorder, transformer: sequential());
    scheduleMicrotask(() {
      if (isClosed) {
        return;
      }
      _subscription = _repository.watch().listen((board) {
        if (!isClosed) {
          add(WatchlistBoardReceived(board));
        }
      });
    });
  }

  final WatchlistRepository _repository;
  StreamSubscription<WatchlistBoard>? _subscription;

  void _onBoard(WatchlistBoardReceived event, Emitter<WatchlistState> emit) {
    emit(
      state.copyWith(
        lists: event.board.lists,
        activeId: event.board.activeId,
        keepActive: false,
        clearAction: true,
      ),
    );
  }

  Future<void> _onCreate(
    WatchlistCreateRequested event,
    Emitter<WatchlistState> emit,
  ) {
    return _emitFailure(emit, () => _repository.create(event.name));
  }

  Future<void> _onRename(
    WatchlistRenameRequested event,
    Emitter<WatchlistState> emit,
  ) {
    return _emitFailure(emit, () => _repository.rename(event.id, event.name));
  }

  Future<void> _onDelete(
    WatchlistDeleteRequested event,
    Emitter<WatchlistState> emit,
  ) {
    return _emitFailure(emit, () => _repository.delete(event.id));
  }

  Future<void> _onSelect(
    WatchlistSelectRequested event,
    Emitter<WatchlistState> emit,
  ) {
    return _emitFailure(emit, () => _repository.select(event.id));
  }

  Future<void> _onAdd(
    WatchlistAddSymbolRequested event,
    Emitter<WatchlistState> emit,
  ) {
    return _emitFailure(
      emit,
      () => _repository.addSymbol(event.id, event.symbol),
    );
  }

  Future<void> _onRemove(
    WatchlistRemoveSymbolRequested event,
    Emitter<WatchlistState> emit,
  ) {
    return _emitFailure(
      emit,
      () => _repository.removeSymbol(event.id, event.symbol),
    );
  }

  Future<void> _onReorder(
    WatchlistReorderRequested event,
    Emitter<WatchlistState> emit,
  ) {
    return _emitFailure(
      emit,
      () => _repository.reorder(
        id: event.id,
        oldIndex: event.oldIndex,
        newIndex: event.newIndex,
      ),
    );
  }

  Future<void> _emitFailure(
    Emitter<WatchlistState> emit,
    Future<Result<void>> Function() action,
  ) async {
    final result = await action();
    if (result is Err<void>) {
      emit(
        state.copyWith(
          actionMessage: result.failure.message,
          actionNonce: state.actionNonce + 1,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

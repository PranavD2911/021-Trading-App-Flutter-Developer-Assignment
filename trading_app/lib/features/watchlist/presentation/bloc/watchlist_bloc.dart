import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_event.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_state.dart';

export 'package:trading_app/features/watchlist/presentation/bloc/watchlist_event.dart';
export 'package:trading_app/features/watchlist/presentation/bloc/watchlist_state.dart';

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

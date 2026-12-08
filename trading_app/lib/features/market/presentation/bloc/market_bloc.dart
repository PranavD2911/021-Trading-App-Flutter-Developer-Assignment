import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';

sealed class MarketEvent extends Equatable {
  const MarketEvent();

  @override
  List<Object?> get props => const [];
}

final class MarketSnapshotReceived extends MarketEvent {
  const MarketSnapshotReceived(this.snapshot);

  final MarketSnapshot snapshot;

  @override
  List<Object?> get props => [snapshot];
}

final class MarketRateChanged extends MarketEvent {
  const MarketRateChanged(this.rate);

  final MarketRate rate;

  @override
  List<Object?> get props => [rate];
}

class MarketState extends Equatable {
  const MarketState({required this.snapshot, required this.rate});

  final MarketSnapshot snapshot;
  final MarketRate rate;

  MarketState copyWith({MarketSnapshot? snapshot, MarketRate? rate}) {
    return MarketState(
      snapshot: snapshot ?? this.snapshot,
      rate: rate ?? this.rate,
    );
  }

  @override
  List<Object?> get props => [snapshot, rate];
}

class MarketBloc extends Bloc<MarketEvent, MarketState> {
  MarketBloc(this._market)
    : super(MarketState(snapshot: _market.current, rate: _market.rate)) {
    on<MarketSnapshotReceived>(_onSnapshot);
    on<MarketRateChanged>(_onRate);
    scheduleMicrotask(() {
      if (isClosed) {
        return;
      }
      _subscription = _market.watch().listen((snapshot) {
        if (!isClosed) {
          add(MarketSnapshotReceived(snapshot));
        }
      });
    });
  }

  final MarketDataRepository _market;
  StreamSubscription<MarketSnapshot>? _subscription;

  void _onSnapshot(MarketSnapshotReceived event, Emitter<MarketState> emit) {
    if (event.snapshot.revision == state.snapshot.revision) {
      return;
    }
    emit(state.copyWith(snapshot: event.snapshot));
  }

  void _onRate(MarketRateChanged event, Emitter<MarketState> emit) {
    _market.setRate(event.rate);
    emit(state.copyWith(rate: _market.rate));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

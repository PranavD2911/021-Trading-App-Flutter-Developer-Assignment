import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/presentation/bloc/market_event.dart';
import 'package:trading_app/features/market/presentation/bloc/market_state.dart';

export 'package:trading_app/features/market/presentation/bloc/market_event.dart';
export 'package:trading_app/features/market/presentation/bloc/market_state.dart';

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

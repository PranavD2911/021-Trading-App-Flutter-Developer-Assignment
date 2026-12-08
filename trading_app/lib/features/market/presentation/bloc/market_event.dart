import 'package:equatable/equatable.dart';
import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';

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

import 'package:equatable/equatable.dart';
import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';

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

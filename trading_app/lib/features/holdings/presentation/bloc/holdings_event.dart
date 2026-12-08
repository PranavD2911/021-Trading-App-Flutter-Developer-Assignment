import 'package:equatable/equatable.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';

sealed class HoldingsEvent extends Equatable {
  const HoldingsEvent();

  @override
  List<Object?> get props => const [];
}

final class HoldingsMarketUpdated extends HoldingsEvent {
  const HoldingsMarketUpdated(this.snapshot);

  final MarketSnapshot snapshot;

  @override
  List<Object?> get props => [snapshot];
}

final class HoldingsAccountUpdated extends HoldingsEvent {
  const HoldingsAccountUpdated(this.account);

  final AccountSnapshot account;

  @override
  List<Object?> get props => [account];
}

final class HoldingsSortChanged extends HoldingsEvent {
  const HoldingsSortChanged(this.sort);

  final HoldingsSort sort;

  @override
  List<Object?> get props => [sort];
}

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/holdings/domain/entities/holding_row_view.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/holdings/domain/services/holdings_projector.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/repositories/account_repository.dart';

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

class HoldingsState extends Equatable {
  const HoldingsState({
    required this.sort,
    required this.symbolOrder,
    required this.rows,
    required this.summary,
    required this.accountRevision,
    required this.marketRevision,
  });

  final HoldingsSort sort;
  final List<String> symbolOrder;
  final Map<String, HoldingRowView> rows;
  final HoldingsSummary summary;
  final int accountRevision;
  final int marketRevision;

  @override
  List<Object?> get props => [
    sort,
    symbolOrder,
    rows,
    summary,
    accountRevision,
    marketRevision,
  ];
}

class HoldingsBloc extends Bloc<HoldingsEvent, HoldingsState> {
  HoldingsBloc({
    required MarketDataRepository market,
    required AccountRepository accounts,
  }) : _marketRepo = market,
       _accounts = accounts,
       _market = market.current,
       _account = accounts.current,
       super(
         _ready(market.current, accounts.current, HoldingsSort.pnlDescending),
       ) {
    _capture(state);
    on<HoldingsMarketUpdated>(_onMarket);
    on<HoldingsAccountUpdated>(_onAccount);
    on<HoldingsSortChanged>(_onSort);
    scheduleMicrotask(() {
      if (isClosed) {
        return;
      }
      _marketSubscription = _marketRepo.watch().listen((snapshot) {
        if (!isClosed) {
          add(HoldingsMarketUpdated(snapshot));
        }
      });
      _accountSubscription = _accounts.watch().listen((account) {
        if (!isClosed) {
          add(HoldingsAccountUpdated(account));
        }
      });
    });
  }

  final MarketDataRepository _marketRepo;
  final AccountRepository _accounts;
  MarketSnapshot _market;
  AccountSnapshot _account;
  HoldingsSort _sort = HoldingsSort.pnlDescending;
  List<String> _symbolOrder = const [];
  Map<String, HoldingRowView> _rows = const {};
  HoldingsSummary _summary = HoldingsSummary.zero;
  StreamSubscription<MarketSnapshot>? _marketSubscription;
  StreamSubscription<AccountSnapshot>? _accountSubscription;

  static HoldingsState _ready(
    MarketSnapshot market,
    AccountSnapshot account,
    HoldingsSort sort,
  ) {
    final projection = projectHoldings(
      account: account,
      market: market,
      sort: sort,
    );
    return HoldingsState(
      sort: sort,
      symbolOrder: List<String>.unmodifiable([
        for (final row in projection.rows) row.symbol,
      ]),
      rows: Map<String, HoldingRowView>.unmodifiable({
        for (final row in projection.rows) row.symbol: row,
      }),
      summary: projection.summary,
      accountRevision: projection.accountRevision,
      marketRevision: projection.marketRevision,
    );
  }

  void _capture(HoldingsState next) {
    _symbolOrder = next.symbolOrder;
    _rows = next.rows;
    _summary = next.summary;
  }

  void _onMarket(HoldingsMarketUpdated event, Emitter<HoldingsState> emit) {
    _market = event.snapshot;
    _publish(emit);
  }

  void _onAccount(HoldingsAccountUpdated event, Emitter<HoldingsState> emit) {
    _account = event.account;
    _publish(emit);
  }

  void _onSort(HoldingsSortChanged event, Emitter<HoldingsState> emit) {
    if (event.sort == _sort) {
      return;
    }
    _sort = event.sort;
    _publish(emit);
  }

  void _publish(Emitter<HoldingsState> emit) {
    final projection = projectHoldings(
      account: _account,
      market: _market,
      sort: _sort,
    );
    final order = [for (final row in projection.rows) row.symbol];
    if (!_sameOrder(order, _symbolOrder)) {
      _symbolOrder = List<String>.unmodifiable(order);
    }
    final nextRows = <String, HoldingRowView>{};
    for (final row in projection.rows) {
      final previous = _rows[row.symbol];
      nextRows[row.symbol] = previous == row ? previous! : row;
    }
    _rows = Map<String, HoldingRowView>.unmodifiable(nextRows);
    if (_summary != projection.summary) {
      _summary = projection.summary;
    }
    final next = HoldingsState(
      sort: _sort,
      symbolOrder: _symbolOrder,
      rows: _rows,
      summary: _summary,
      accountRevision: projection.accountRevision,
      marketRevision: projection.marketRevision,
    );
    _capture(next);
    emit(next);
  }

  bool _sameOrder(List<String> a, List<String> b) {
    if (identical(a, b) || a.length != b.length) {
      if (identical(a, b)) {
        return true;
      }
      if (a.length != b.length) {
        return false;
      }
    }
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  Future<void> close() async {
    await _marketSubscription?.cancel();
    await _accountSubscription?.cancel();
    return super.close();
  }
}

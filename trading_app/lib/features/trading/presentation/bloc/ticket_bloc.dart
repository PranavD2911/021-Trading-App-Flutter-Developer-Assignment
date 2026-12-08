import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/util/id_factory.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';
import 'package:trading_app/features/trading/domain/repositories/account_repository.dart';
import 'package:trading_app/features/trading/domain/services/quantity_parser.dart';

enum TicketPhase { editing, submitting, filled }

sealed class TicketEvent extends Equatable {
  const TicketEvent();

  @override
  List<Object?> get props => const [];
}

final class TicketSideChanged extends TicketEvent {
  const TicketSideChanged(this.side);

  final OrderSide side;

  @override
  List<Object?> get props => [side];
}

final class TicketQuantityChanged extends TicketEvent {
  const TicketQuantityChanged(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

final class TicketQuoteUpdated extends TicketEvent {
  const TicketQuoteUpdated(this.quote);

  final Quote quote;

  @override
  List<Object?> get props => [quote];
}

final class TicketAccountUpdated extends TicketEvent {
  const TicketAccountUpdated(this.account);

  final AccountSnapshot account;

  @override
  List<Object?> get props => [account];
}

final class TicketSubmitted extends TicketEvent {
  const TicketSubmitted();
}

class TicketState extends Equatable {
  const TicketState({
    required this.symbol,
    required this.side,
    required this.quantityText,
    required this.quote,
    required this.cashPaise,
    required this.heldQuantity,
    required this.phase,
    required this.message,
    required this.receipt,
    required this.requestId,
  });

  final String symbol;
  final OrderSide side;
  final String quantityText;
  final Quote? quote;
  final int cashPaise;
  final int heldQuantity;
  final TicketPhase phase;
  final String? message;
  final OrderReceipt? receipt;
  final String requestId;

  int? get parsedQuantity {
    final parsed = parseShareQuantity(quantityText);
    return parsed is Success<int> ? parsed.value : null;
  }

  int? get projectedPaise {
    final quantity = parsedQuantity;
    final price = quote?.ltpPaise;
    if (quantity == null || price == null) {
      return null;
    }
    return multiplyMoney(quantity, price);
  }

  String? get validationMessage {
    if (phase == TicketPhase.submitting || phase == TicketPhase.filled) {
      return null;
    }
    if (quote == null) {
      return 'Live price is unavailable';
    }
    final parsed = parseShareQuantity(quantityText);
    if (parsed is Err<int>) {
      return parsed.failure.message;
    }
    final quantity = (parsed as Success<int>).value;
    final projected = multiplyMoney(quantity, quote!.ltpPaise);
    if (projected == null) {
      return 'Order value is too large';
    }
    if (side == OrderSide.buy && projected > cashPaise) {
      return 'Not enough cash for this order';
    }
    if (side == OrderSide.sell && quantity > heldQuantity) {
      return 'Not enough shares to sell';
    }
    return null;
  }

  bool get canSubmit =>
      phase == TicketPhase.editing && validationMessage == null;

  TicketState copyWith({
    OrderSide? side,
    String? quantityText,
    Quote? quote,
    int? cashPaise,
    int? heldQuantity,
    TicketPhase? phase,
    String? message,
    bool clearMessage = false,
    OrderReceipt? receipt,
    String? requestId,
  }) {
    return TicketState(
      symbol: symbol,
      side: side ?? this.side,
      quantityText: quantityText ?? this.quantityText,
      quote: quote ?? this.quote,
      cashPaise: cashPaise ?? this.cashPaise,
      heldQuantity: heldQuantity ?? this.heldQuantity,
      phase: phase ?? this.phase,
      message: clearMessage ? null : (message ?? this.message),
      receipt: receipt ?? this.receipt,
      requestId: requestId ?? this.requestId,
    );
  }

  @override
  List<Object?> get props => [
    symbol,
    side,
    quantityText,
    quote,
    cashPaise,
    heldQuantity,
    phase,
    message,
    receipt,
    requestId,
  ];
}

class TicketBloc extends Bloc<TicketEvent, TicketState> {
  TicketBloc({
    required String symbol,
    required MarketDataRepository market,
    required AccountRepository accounts,
    required IdFactory ids,
  }) : _market = market,
       _accounts = accounts,
       _ids = ids,
       super(
         TicketState(
           symbol: symbol,
           side: OrderSide.buy,
           quantityText: '',
           quote: market.quoteFor(symbol),
           cashPaise: accounts.current.cashPaise,
           heldQuantity: accounts.current.heldQuantity(symbol),
           phase: TicketPhase.editing,
           message: null,
           receipt: null,
           requestId: ids.next('order'),
         ),
       ) {
    on<TicketSideChanged>(_onSide);
    on<TicketQuantityChanged>(_onQuantity);
    on<TicketQuoteUpdated>(_onQuote);
    on<TicketAccountUpdated>(_onAccount);
    on<TicketSubmitted>(_onSubmit, transformer: sequential());
    scheduleMicrotask(() {
      if (isClosed) {
        return;
      }
      _quoteSubscription = _market.watchSymbol(symbol).listen((quote) {
        if (!isClosed) {
          add(TicketQuoteUpdated(quote));
        }
      });
      _accountSubscription = _accounts.watch().listen((account) {
        if (!isClosed) {
          add(TicketAccountUpdated(account));
        }
      });
    });
  }

  final MarketDataRepository _market;
  final AccountRepository _accounts;
  final IdFactory _ids;
  StreamSubscription<Quote>? _quoteSubscription;
  StreamSubscription<AccountSnapshot>? _accountSubscription;

  void _onSide(TicketSideChanged event, Emitter<TicketState> emit) {
    if (state.phase != TicketPhase.editing) {
      return;
    }
    emit(state.copyWith(side: event.side, clearMessage: true));
  }

  void _onQuantity(TicketQuantityChanged event, Emitter<TicketState> emit) {
    if (state.phase != TicketPhase.editing) {
      return;
    }
    emit(state.copyWith(quantityText: event.text, clearMessage: true));
  }

  void _onQuote(TicketQuoteUpdated event, Emitter<TicketState> emit) {
    final current = state.quote;
    if (current != null &&
        current.ltpPaise == event.quote.ltpPaise &&
        current.previousLtpPaise == event.quote.previousLtpPaise &&
        current.referenceClosePaise == event.quote.referenceClosePaise) {
      return;
    }
    emit(state.copyWith(quote: event.quote));
  }

  void _onAccount(TicketAccountUpdated event, Emitter<TicketState> emit) {
    final held = event.account.heldQuantity(state.symbol);
    if (held == state.heldQuantity &&
        event.account.cashPaise == state.cashPaise) {
      return;
    }
    emit(
      state.copyWith(cashPaise: event.account.cashPaise, heldQuantity: held),
    );
  }

  Future<void> _onSubmit(
    TicketSubmitted event,
    Emitter<TicketState> emit,
  ) async {
    if (state.phase != TicketPhase.editing) {
      return;
    }
    final validation = state.validationMessage;
    if (validation != null) {
      emit(state.copyWith(message: validation));
      return;
    }
    final quantity = state.parsedQuantity;
    if (quantity == null) {
      emit(state.copyWith(message: 'Enter a quantity'));
      return;
    }
    emit(state.copyWith(phase: TicketPhase.submitting, clearMessage: true));
    final result = await _accounts.placeOrder(
      PlaceOrderRequest(
        requestId: state.requestId,
        symbol: state.symbol,
        side: state.side,
        quantity: quantity,
      ),
    );
    switch (result) {
      case Success(:final value):
        emit(
          state.copyWith(
            phase: TicketPhase.filled,
            receipt: value,
            clearMessage: true,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            phase: TicketPhase.editing,
            message: failure.message,
            requestId: _ids.next('order'),
          ),
        );
    }
  }

  @override
  Future<void> close() async {
    await _quoteSubscription?.cancel();
    await _accountSubscription?.cancel();
    return super.close();
  }
}

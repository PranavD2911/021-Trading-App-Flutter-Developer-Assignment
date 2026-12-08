import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/core/util/id_factory.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';
import 'package:trading_app/features/trading/domain/repositories/account_repository.dart';
import 'package:trading_app/features/trading/presentation/bloc/ticket_event.dart';
import 'package:trading_app/features/trading/presentation/bloc/ticket_state.dart';

export 'package:trading_app/features/trading/presentation/bloc/ticket_event.dart';
export 'package:trading_app/features/trading/presentation/bloc/ticket_state.dart';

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

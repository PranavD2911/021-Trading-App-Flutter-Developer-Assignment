import 'package:equatable/equatable.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';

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

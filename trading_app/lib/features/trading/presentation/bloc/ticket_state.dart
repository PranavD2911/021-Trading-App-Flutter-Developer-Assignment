import 'package:equatable/equatable.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/services/quantity_parser.dart';

enum TicketPhase { editing, submitting, filled }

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

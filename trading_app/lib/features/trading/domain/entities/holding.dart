import 'package:equatable/equatable.dart';

class Holding extends Equatable {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.costBasisPaise,
  });

  final String symbol;
  final int quantity;
  final int costBasisPaise;

  @override
  List<Object?> get props => [symbol, quantity, costBasisPaise];
}

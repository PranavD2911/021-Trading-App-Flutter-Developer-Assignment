import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';

class Quote extends Equatable {
  const Quote({
    required this.symbol,
    required this.ltpPaise,
    required this.referenceClosePaise,
    required this.previousLtpPaise,
    required this.timestamp,
    required this.sequence,
  });

  final String symbol;
  final int ltpPaise;
  final int referenceClosePaise;
  final int previousLtpPaise;
  final DateTime timestamp;

  /// Monotonic feed sequence. Equal to the snapshot revision that published it.
  final int sequence;

  int get sessionChangePaise => ltpPaise - referenceClosePaise;

  int? get sessionChangeHundredths =>
      percentHundredths(sessionChangePaise, referenceClosePaise);

  bool get tickedUp => ltpPaise > previousLtpPaise;
  bool get tickedDown => ltpPaise < previousLtpPaise;

  @override
  List<Object?> get props => [
    symbol,
    ltpPaise,
    referenceClosePaise,
    previousLtpPaise,
    timestamp,
    sequence,
  ];
}

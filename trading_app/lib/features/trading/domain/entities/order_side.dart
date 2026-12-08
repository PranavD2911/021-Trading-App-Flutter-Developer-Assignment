enum OrderSide { buy, sell }

extension OrderSideLabel on OrderSide {
  String get label => switch (this) {
    OrderSide.buy => 'Buy',
    OrderSide.sell => 'Sell',
  };

  String get storageValue => switch (this) {
    OrderSide.buy => 'buy',
    OrderSide.sell => 'sell',
  };

  static OrderSide parse(String value) {
    return switch (value) {
      'buy' => OrderSide.buy,
      'sell' => OrderSide.sell,
      _ => throw FormatException('Unknown order side: $value'),
    };
  }
}

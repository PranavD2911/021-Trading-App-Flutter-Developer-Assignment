/// Default is unrealized P&L amount, high to low.
/// Symbol A–Z breaks ties for P&L and current value.
enum HoldingsSort { pnlDescending, symbolAscending, valueDescending }

extension HoldingsSortLabel on HoldingsSort {
  String get label => switch (this) {
    HoldingsSort.pnlDescending => 'Sort: P&L high to low',
    HoldingsSort.symbolAscending => 'Sort: Symbol A to Z',
    HoldingsSort.valueDescending => 'Sort: Value high to low',
  };
}

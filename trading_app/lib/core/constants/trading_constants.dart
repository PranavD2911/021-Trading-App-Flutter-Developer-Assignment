/// ₹1,00,000.00 seeded exactly once for a new database.
const int initialCashPaise = 10000000;

/// Positive whole shares. Larger values are rejected before any write.
const int maxShareQuantity = 100000;

/// ₹1.00. The mock walk never prints a price below this.
const int minimumPricePaise = 100;

/// ₹1,00,000.00. The mock walk never prints a price above this.
const int maximumPricePaise = 10000000;

const String defaultWatchlistName = 'My Watchlist';
const String defaultWatchlistId = 'wl-default';
const String preferenceActiveWatchlist = 'active_watchlist_id';
const int maxWatchlistNameLength = 40;

const String simulatedTradingLabel = 'Simulated trading — no real money';

/// Normal mode ticks one symbol on this interval (10 symbols ≈ 1 Hz each).
const Duration normalTickInterval = Duration(milliseconds: 100);

/// Stress mode ticks one symbol on this interval (10 symbols = 50 Hz).
const Duration stressTickInterval = Duration(milliseconds: 20);

/// Extreme mode ticks one symbol on this interval (10 symbols = 100 Hz).
const Duration extremeTickInterval = Duration(milliseconds: 10);

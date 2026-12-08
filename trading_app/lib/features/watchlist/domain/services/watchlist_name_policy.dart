import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/errors/app_failure.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';

/// Trims the name and enforces a non-empty, case-insensitive unique name.
Result<String> normalizeWatchlistName(
  String raw, {
  required Iterable<Watchlist> existing,
  String? exceptId,
}) {
  final name = raw.trim();
  if (name.isEmpty) {
    return const Err(ValidationFailure('Enter a name'));
  }
  if (name.length > maxWatchlistNameLength) {
    return const Err(ValidationFailure('Name must be 40 characters or fewer'));
  }
  final key = name.toLowerCase();
  for (final list in existing) {
    if (list.id == exceptId) {
      continue;
    }
    if (list.name.trim().toLowerCase() == key) {
      return Err(ValidationFailure('A watchlist named "$name" already exists'));
    }
  }
  return Success(name);
}

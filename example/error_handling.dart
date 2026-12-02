// Catching errors by category or code, and reading the rate-limit state.
//
// Runs with or without OUREA_API_KEY (a free API key, 1,000 coordinate
// forecasts a month).

import 'package:ensemble_weather/ensemble_weather.dart';

Future<void> main() async {
  final client = OureaClient(); // reads OUREA_API_KEY, if set
  try {
    // A Pro-only option: per-model breakdowns. A free key or no key gets
    // 403 PRO_REQUIRED; a Pro key gets the forecast.
    try {
      await client.getForecast('or/mt-hood-meadows', models: true);
      print('models: served (a Pro key)');
    } on PermissionDeniedException catch (e) {
      print('needs Pro: ${e.code}: ${e.message}');
    }

    // A forecast by coordinates. A free key has 1,000 a month; past that the
    // API answers 429 MONTHLY_QUOTA_EXCEEDED until 00:00 UTC on the 1st, and
    // retryAfter says how long that is. With no key it is PRO_REQUIRED, and
    // may name a nearby location that needs no key.
    try {
      await client.getPointForecast(45.33, -121.67);
      print('coordinates: served');
    } on RateLimitException catch (e) {
      if (e.code == 'MONTHLY_QUOTA_EXCEEDED') {
        print('monthly coordinate allowance used up; '
            'resets in ${e.retryAfter?.inSeconds} s');
      } else {
        print('rate limited; retry after ${e.retryAfter}');
      }
    } on PermissionDeniedException catch (e) {
      final near = e.nearestLocation;
      if (near != null) {
        print('no key: try ${near.url} (${near.slug}, ${near.distanceKm} km '
            'away)');
      } else {
        print('no key: ${e.code}: ${e.message}');
      }
    }

    // Coordinates outside the forecast domain (CONUS).
    try {
      await client.getPointForecast(45.0, 10.0);
    } on OutsideCoverageException catch (e) {
      print('outside coverage: ${e.code}: ${e.message}');
    } on PermissionDeniedException catch (e) {
      // No key: PRO_REQUIRED comes first.
      print('no key: ${e.code}');
    }

    // Any API error carries the status, the code (verbatim) and a request id.
    try {
      await client.getForecast('or/no-such-place');
    } on NotFoundException catch (e) {
      print('${e.status} ${e.code}: ${e.message} (request id ${e.requestId})');
      print('see ${e.docUrl}');
    } on RateLimitException catch (e) {
      print('rate limited; retry after ${e.retryAfter}');
    } on ApiException catch (e) {
      print('API error ${e.status} ${e.code}');
    }

    // Rate-limit state is what the server reported on the last response. It
    // is absent on anonymous responses the edge may share between callers.
    final forecast = await client.getForecast('or/mt-hood-meadows');
    final limit = forecast.rateLimit ?? client.rateLimit;
    if (limit == null) {
      print('rate limit: not reported on this (edge-cacheable) response');
    } else {
      print('rate limit: ${limit.remaining} of ${limit.limit} left, '
          'resets in ${limit.reset} s');
    }
  } finally {
    client.close();
  }
}

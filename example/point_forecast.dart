// A forecast at coordinates and a chosen elevation, with a free API key.
//
// A free API key gets 1,000 coordinate forecasts a month. Make one at
// https://oureawx.com/account and export it as OUREA_API_KEY; without one
// this example says so and exits 0.

import 'dart:io';

import 'package:ensemble_weather/ensemble_weather.dart';

Future<void> main() async {
  // free API key, 1,000 coordinate forecasts a month
  final apiKey = Platform.environment['OUREA_API_KEY'] ?? '';
  if (apiKey.isEmpty) {
    print('point_forecast: set OUREA_API_KEY to your free API key to run '
        'this example.');
    return;
  }
  final client = OureaClient(apiKey: apiKey);
  try {
    final forecast = await client.getPointForecast(45.3311, -121.6649,
        elevationM: 2000, maxHours: 48);
    final point = forecast.point;
    if (point != null) {
      print('Forecast at ${point.lat}, ${point.lon}, ${point.elevation} m '
          '(${point.elevationSource})');
    }
    for (final hour in forecast.series.timeseries) {
      final wind = hour.ensemble.windSpeed;
      print('${hour.validTime.toUtc()}  median wind ${wind.median} m/s, '
          'p90 ${wind.p90} m/s');
    }
  } finally {
    client.close();
  }
}

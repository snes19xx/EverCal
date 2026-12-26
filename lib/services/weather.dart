/// weather.dart
///
/// Open-Meteo current conditions plus a 7-day daily forecast, and the words
/// the day column uses to describe them.

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models.dart';

enum WeatherKind { clear, partlyCloudy, fog, rain, snow, thunder }

WeatherKind kindForCode(int code) {
  if (code <= 1) return WeatherKind.clear;
  if (code <= 3) return WeatherKind.partlyCloudy;
  if (code <= 48) return WeatherKind.fog;
  if (code <= 65) return WeatherKind.rain;
  if (code <= 75) return WeatherKind.snow;
  return WeatherKind.thunder;
}

class DayWeather {
  final DateTime date;
  // Set for current conditions; high and low are set for forecast days.
  final double? temp;
  final double? high;
  final double? low;
  final WeatherKind kind;

  const DayWeather({
    required this.date,
    required this.kind,
    this.temp,
    this.high,
    this.low,
  });
}

class WeatherReport {
  final DayWeather? current;
  final Map<DateTime, DayWeather> daily;

  const WeatherReport({this.current, this.daily = const {}});

  // Today gets current conditions, the next 7 days get the forecast, and
  // anything else gets nothing.
  DayWeather? forDate(DateTime date, DateTime today) {
    final d = DateTime(date.year, date.month, date.day);
    final t = DateTime(today.year, today.month, today.day);
    final ahead = d.difference(t).inDays;
    if (ahead == 0) return current ?? daily[d];
    if (ahead < 1 || ahead > 7) return null;
    return daily[d];
  }
}

Uri weatherUri(double lat, double lon) => Uri.parse(
    'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon'
    '&current=temperature_2m,weather_code&temperature_unit=celsius'
    '&daily=temperature_2m_max,temperature_2m_min,weather_code'
    '&forecast_days=8&timezone=auto');

WeatherReport parseWeather(Map<String, dynamic> json) {
  DayWeather? current;
  final now = DateTime.now();
  try {
    final c = json['current'];
    if (c is Map) {
      current = DayWeather(
        date: DateTime(now.year, now.month, now.day),
        temp: (c['temperature_2m'] as num).toDouble(),
        kind: kindForCode((c['weather_code'] as num).toInt()),
      );
    }
  } catch (_) {}

  final daily = <DateTime, DayWeather>{};
  try {
    final d = json['daily'];
    if (d is Map) {
      final times = d['time'] as List;
      for (var i = 0; i < times.length; i++) {
        final day = DateTime.parse(times[i] as String);
        daily[day] = DayWeather(
          date: day,
          high: (d['temperature_2m_max'][i] as num).toDouble(),
          low: (d['temperature_2m_min'][i] as num).toDouble(),
          kind: kindForCode((d['weather_code'][i] as num).toInt()),
        );
      }
    }
  } catch (_) {}

  return WeatherReport(current: current, daily: daily);
}

Future<WeatherReport?> fetchWeather(double lat, double lon,
    {http.Client? client}) async {
  final c = client ?? http.Client();
  try {
    final res = await c.get(weatherUri(lat, lon));
    if (res.statusCode != 200) return null;
    return parseWeather(json.decode(res.body) as Map<String, dynamic>);
  } catch (_) {
    return null;
  } finally {
    if (client == null) c.close();
  }
}

// Saved location, else a guess from the IP address, else Toronto.
Future<(double, double)> resolveLocation(Map<String, dynamic> settings,
    {http.Client? client}) async {
  final lat = settings['weather_lat'];
  final lon = settings['weather_lon'];
  if (lat is num && lon is num) return (lat.toDouble(), lon.toDouble());

  final c = client ?? http.Client();
  try {
    final res = await c.get(Uri.parse('http://ip-api.com/json'));
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      return (
        (data['lat'] as num).toDouble(),
        (data['lon'] as num).toDouble()
      );
    }
  } catch (_) {
  } finally {
    if (client == null) c.close();
  }
  return (43.6617, -79.3951);
}

// The best match for a typed name; null when there is none.
Future<({String name, double lat, double lon})?> findCity(
  String name, {
  http.Client? client,
}) async {
  final c = client ?? http.Client();
  try {
    final res = await c.get(
      Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': name,
        'count': '1',
        'format': 'json',
      }),
    );
    if (res.statusCode != 200) throw HttpException('${res.statusCode}');
    final results = json.decode(res.body)['results'];
    if (results is! List || results.isEmpty) return null;
    final loc = results.first;
    return (
      name: loc['name'] as String,
      lat: (loc['latitude'] as num).toDouble(),
      lon: (loc['longitude'] as num).toDouble(),
    );
  } finally {
    if (client == null) c.close();
  }
}

String formatTemp(double celsius, WeatherUnit unit) {
  final v = switch (unit) {
    WeatherUnit.celsius => celsius,
    WeatherUnit.fahrenheit => celsius * 9 / 5 + 32,
    WeatherUnit.kelvin => celsius + 273.15,
  };
  final n = v.round();
  final digits = n < 0 ? '−${-n}' : '$n';
  return unit == WeatherUnit.kelvin ? '$digits K' : '$digits°';
}

const _words = {
  WeatherKind.clear: 'clear sky',
  WeatherKind.partlyCloudy: 'partly cloudy',
  WeatherKind.fog: 'fog',
  WeatherKind.rain: 'rain',
  WeatherKind.snow: 'snow',
  WeatherKind.thunder: 'thunderstorm',
};

String weatherSentence(DayWeather w, WeatherUnit unit) {
  final word = _words[w.kind]!;
  if (w.temp != null) return '${formatTemp(w.temp!, unit)}, $word';
  final cap = word[0].toUpperCase() + word.substring(1);
  return '$cap, ${formatTemp(w.low!, unit)} to ${formatTemp(w.high!, unit)}';
}

import 'package:ever_cal/models.dart';
import 'package:ever_cal/services/weather.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final today = DateTime(2026, 12, 16);

  Map<String, dynamic> sample() => {
        'current': {'temperature_2m': -4.4, 'weather_code': 71},
        'daily': {
          'time': [
            for (var i = 0; i < 8; i++)
              '2026-12-${(16 + i).toString().padLeft(2, '0')}'
          ],
          'temperature_2m_max': [for (var i = 0; i < 8; i++) 2.0 + i],
          'temperature_2m_min': [for (var i = 0; i < 8; i++) -5.0 + i],
          'weather_code': [for (var i = 0; i < 8; i++) 71],
        },
      };

  test('forDate today returns current', () {
    final r = parseWeather(sample());
    expect(r.forDate(today, today)!.temp, -4.4);
  });

  test('forDate 7 days ahead returns daily', () {
    final r = parseWeather(sample());
    final d = r.forDate(DateTime(2026, 12, 23), today)!;
    expect(d.high, 9.0);
    expect(d.low, 2.0);
    expect(d.temp, isNull);
  });

  test('forDate 8 days ahead returns null', () {
    expect(parseWeather(sample()).forDate(DateTime(2026, 12, 24), today),
        isNull);
  });

  test('forDate yesterday returns null', () {
    expect(parseWeather(sample()).forDate(DateTime(2026, 12, 15), today),
        isNull);
  });

  test('parseWeather without daily keeps current', () {
    final r = parseWeather({'current': sample()['current']});
    expect(r.current!.kind, WeatherKind.snow);
    expect(r.daily, isEmpty);
  });

  test('parseWeather with empty map returns empty report', () {
    final r = parseWeather({});
    expect(r.current, isNull);
    expect(r.daily, isEmpty);
  });

  test('fetchWeather on 500 returns null', () async {
    final client = MockClient((_) async => http.Response('nope', 500));
    expect(await fetchWeather(43.6, -79.4, client: client), isNull);
  });

  test('kindForCode keeps the old thresholds', () {
    expect(kindForCode(1), WeatherKind.clear);
    expect(kindForCode(3), WeatherKind.partlyCloudy);
    expect(kindForCode(45), WeatherKind.fog);
    expect(kindForCode(61), WeatherKind.rain);
    expect(kindForCode(73), WeatherKind.snow);
    expect(kindForCode(95), WeatherKind.thunder);
  });

  test('formatTemp uses a true minus and units', () {
    expect(formatTemp(-4.4, WeatherUnit.celsius), '−4°');
    expect(formatTemp(0, WeatherUnit.kelvin), '273 K');
    expect(formatTemp(0, WeatherUnit.fahrenheit), '32°');
  });

  test('weatherSentence for today and for a forecast', () {
    final r = parseWeather(sample());
    expect(weatherSentence(r.current!, WeatherUnit.celsius), '−4°, snow');
    expect(weatherSentence(r.daily[DateTime(2026, 12, 16)]!, WeatherUnit.celsius),
        'Snow, −5° to 2°');
  });

  test('weatherUri asks for 8 days of daily forecast', () {
    final u = weatherUri(43.6, -79.4).toString();
    expect(u, contains('forecast_days=8'));
    expect(u, contains('daily=temperature_2m_max,temperature_2m_min,weather_code'));
  });
}

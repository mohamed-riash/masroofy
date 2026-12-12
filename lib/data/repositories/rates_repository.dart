import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RatesSnapshot extends Equatable {
  const RatesSnapshot({
    required this.usdRates,
    required this.goldUsdPerOunce,
    required this.fetchedAt,
  });

  /// Units of each currency per 1 USD.
  final Map<String, double> usdRates;

  /// Spot gold price in USD per troy ounce (0 when unavailable).
  final double goldUsdPerOunce;
  final DateTime fetchedAt;

  static const double gramsPerOunce = 31.1034768;
  static const List<String> displayCurrencies = [
    'USD', 'EUR', 'GBP', 'SAR', 'AED', 'KWD', 'QAR',
  ];

  /// How many [to] units one [from] unit buys.
  double? convert(double amount, String from, String to) {
    final f = usdRates[from];
    final t = usdRates[to];
    if (f == null || t == null || f == 0) return null;
    return amount / f * t;
  }

  /// Price of one gram of gold of [karat] in [currency].
  double? goldGram(int karat, String currency) {
    if (goldUsdPerOunce <= 0) return null;
    final perGramUsd = goldUsdPerOunce / gramsPerOunce * karat / 24;
    return convert(perGramUsd, 'USD', currency);
  }

  /// Egyptian gold pound: 8 grams of 21K.
  double? goldPound(String currency) {
    final g = goldGram(21, currency);
    return g == null ? null : g * 8;
  }

  Map<String, dynamic> toJson() => {
        'usdRates': usdRates,
        'gold': goldUsdPerOunce,
        'fetchedAt': fetchedAt.toIso8601String(),
      };

  static RatesSnapshot? fromJson(Map<String, dynamic> json) {
    final rates = json['usdRates'];
    final at = DateTime.tryParse('${json['fetchedAt']}');
    if (rates is! Map || at == null) return null;
    return RatesSnapshot(
      usdRates: {
        for (final e in rates.entries)
          if (e.value is num) '${e.key}': (e.value as num).toDouble(),
      },
      goldUsdPerOunce: (json['gold'] as num?)?.toDouble() ?? 0,
      fetchedAt: at,
    );
  }

  @override
  List<Object?> get props => [usdRates, goldUsdPerOunce, fetchedAt];
}

class RatesRepository {
  RatesRepository(this._prefs, [Dio? dio])
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ));

  final SharedPreferences _prefs;
  final Dio _dio;
  static const _cacheKey = 'rates_cache_v1';

  RatesSnapshot? cached() {
    final raw = _prefs.getString(_cacheKey);
    if (raw == null) return null;
    try {
      return RatesSnapshot.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<RatesSnapshot> fetch() async {
    final ratesRes =
        await _dio.get<Map<String, dynamic>>('https://api.exchangerate-api.com/v4/latest/USD');
    final rawRates = ratesRes.data?['rates'];
    if (rawRates is! Map) throw const FormatException('rates');
    final rates = <String, double>{
      for (final e in rawRates.entries)
        if (e.value is num) '${e.key}': (e.value as num).toDouble(),
    };

    var gold = 0.0;
    try {
      final goldRes =
          await _dio.get<Map<String, dynamic>>('https://api.gold-api.com/price/XAU');
      gold = (goldRes.data?['price'] as num?)?.toDouble() ?? 0;
    } catch (_) {
      // Gold is optional; keep the last known value if any.
      gold = cached()?.goldUsdPerOunce ?? 0;
    }

    final snapshot = RatesSnapshot(
      usdRates: rates,
      goldUsdPerOunce: gold,
      fetchedAt: DateTime.now(),
    );
    await _prefs.setString(_cacheKey, jsonEncode(snapshot.toJson()));
    return snapshot;
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;

// ═══════════════════════════════════════════════════════════════════════════════
//  CURRENCY SERVICE
//  Fetches live ETB → EUR rate from Frankfurter API (no API key required).
//  Formula: displayEUR = etbPrice × rate + 1.75 + 0.30
//  The 1.75 is the platform fee, 0.30 is payment processing.
// ═══════════════════════════════════════════════════════════════════════════════
class CurrencyService {
  static const _baseUrl = 'https://api.frankfurter.app/latest?from=ETB&to=EUR';

  static const double fallbackRate = 0.00694;

  static const double platformFee = 1.75;
  static const double processingFee = 0.30;
  static const double totalFixedFees = platformFee + processingFee;

  Future<double> fetchRate() async {
    try {
      final response = await http
          .get(Uri.parse(_baseUrl))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final rate = (data['rates']['EUR'] as num).toDouble();
        return rate;
      }
    } catch (_) {
      // Network unavailable — use fallback silently
    }
    return fallbackRate;
  }

  double convert(double etb, double rate) {
    return etb * rate + totalFixedFees;
  }

  static String formatEur(double eur) => '€${eur.toStringAsFixed(2)}';
  static String formatEtb(double etb) => '${etb.toStringAsFixed(0)} ETB';
}

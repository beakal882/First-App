import 'dart:async';
import 'package:flutter/material.dart';
import '../services/currency_service.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  CURRENCY PROVIDER
//  Wraps CurrencyService for use with Provider.
//  Refreshes rate on construction and every 30 minutes.
//
//  FIX: this is the ONE canonical CurrencyProvider. A second, bare-bones
//  version was also floating around (only `rate` + a manual `init()` that
//  nothing ever called). If that file still exists anywhere in the project,
//  delete it — having two classes named CurrencyProvider either fails to
//  compile or silently shadows this one, leaving prices stuck on the
//  fallback rate forever with no loading state.
// ═══════════════════════════════════════════════════════════════════════════════
class CurrencyProvider extends ChangeNotifier {
  final CurrencyService _service = CurrencyService();

  double _rate = CurrencyService.fallbackRate;
  bool _isLoading = true;
  String? _lastUpdated;

  Timer? _refreshTimer;

  double get rate => _rate;
  bool get isLoading => _isLoading;
  String? get lastUpdated => _lastUpdated;

  CurrencyProvider() {
    _fetchRate();
    _refreshTimer = Timer.periodic(
      const Duration(minutes: 30),
      (_) => _fetchRate(),
    );
  }

  Future<void> _fetchRate() async {
    _isLoading = true;
    notifyListeners();

    _rate = await _service.fetchRate();
    _lastUpdated = _formattedNow();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() => _fetchRate();

  double convert(double etb) => _service.convert(etb, _rate);
  String displayEur(double etb) => CurrencyService.formatEur(convert(etb));
  String displayEtb(double etb) => CurrencyService.formatEtb(etb);

  String _formattedNow() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}

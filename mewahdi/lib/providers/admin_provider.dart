// lib/providers/admin_provider.dart
//
// All financial aggregation and math is done by the getAdminSummary
// Cloud Function. This provider stores and exposes the results.
// The flutter layer contains zero business logic for money calculations.

import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';
import '../services/cloud_function_service.dart';

class AdminProvider extends ChangeNotifier {
  final FirestoreService _db = FirestoreService();
  final CloudFunctionService _fn = CloudFunctionService();

  // Order list — for the orders tab display only (stream, limited to 100)
  List<RequestModel> _allOrders = [];

  // Summary from backend — replaces all client-side math
  AdminSummary? _summary;

  bool _isLoading = false;
  bool _initialised = false;
  Timer? _refreshTimer;
  StreamSubscription? _ordersSub;

  List<RequestModel> get allOrders => _allOrders;
  bool get isLoading => _isLoading;
  bool get hasSummary => _summary != null;

  // ── Status counts ──────────────────────────────────────────────────────────
  int get pendingCount => _summary?.statusCounts['pending'] ?? 0;
  int get paidCount => _summary?.statusCounts['paid'] ?? 0;
  int get dispatchedCount => _summary?.statusCounts['dispatched'] ?? 0;
  int get deliveredCount => _summary?.statusCounts['delivered'] ?? 0;
  int get declinedCount => _summary?.statusCounts['declined'] ?? 0;
  int get totalOrders => _summary?.totalOrders ?? 0;
  int get monthOrderCount => _summary?.monthOrderCount ?? 0;

  // ── Financial summary — values come from backend, never computed here ───────
  double get monthPlatformRevenue =>
      _summary?.financial.monthPlatformRevenue ?? 0.0;
  double get monthFoodFloat => _summary?.financial.monthFoodFloat ?? 0.0;
  double get monthlyWireAmount => _summary?.financial.monthlyWireAmount ?? 0.0;
  double get monthlyStripeFees => _summary?.financial.monthlyStripeFees ?? 0.0;
  double get monthlyNetRevenue => _summary?.financial.monthlyNetRevenue ?? 0.0;
  double get ethiopianCoMonthlyCost =>
      _summary?.financial.ethiopianCoMonthlyCost ?? 0.0;
  double get monthlyWireBuffer => _summary?.financial.monthlyWireBuffer ?? 0.0;
  double get foodCostPerOrderEur =>
      _summary?.financial.foodCostPerOrderEur ?? 0.0;

  Future<void> init() async {
    if (_initialised) return;
    _initialised = true;
    _isLoading = true;
    notifyListeners();

    // Stream the orders list for the orders tab — display only
    _ordersSub = _db.allOrdersStream().listen((orders) {
      _allOrders = orders;
      notifyListeners();
    });

    await _refreshSummary();

    // Refresh the admin summary every 60 seconds
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _refreshSummary(),
    );
  }

  Future<void> _refreshSummary() async {
    try {
      _summary = await _fn.getAdminSummary();
    } catch (e) {
      debugPrint('AdminProvider._refreshSummary error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> manualRefresh() => _refreshSummary();

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _ordersSub?.cancel();
    super.dispose();
  }
}

// lib/providers/request_provider.dart
//
// All mutating operations are routed through CloudFunctionService.
// Read-only streams remain directly on FirestoreService (efficient, real-time).
// markPaid() has been removed — payment confirmation is handled by the
// Stripe webhook Cloud Function (stripeWebhook), not by the client.

import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/cloud_function_service.dart';
import '../core/constants/app_constants.dart';

// lib/providers/providers.dart
export 'auth_provider.dart';
export 'menu_provider.dart';
export 'admin_provider.dart';
export 'currency_provider.dart';
export 'request_provider.dart';

class RequestProvider extends ChangeNotifier {
  final FirestoreService _db = FirestoreService();
  final CloudFunctionService _fn = CloudFunctionService();

  List<RequestModel> _pendingRequests = [];
  List<RequestModel> _myRequests = [];
  List<RequestModel> _myHostings = [];
  RequestModel? _lastCreatedRequest;

  bool _isLoading = false;
  String? _error;

  StreamSubscription? _pendingSub;
  StreamSubscription? _myRequestsSub;
  StreamSubscription? _myHostingsSub;

  List<RequestModel> get pendingRequests => _pendingRequests;
  List<RequestModel> get myRequests => _myRequests;
  List<RequestModel> get myHostings => _myHostings;
  RequestModel? get lastCreatedRequest => _lastCreatedRequest;

  bool get isLoading => _isLoading;
  String? get error => _error;

  // ── Read streams — remain direct (reads are safe, rules scope them) ────────

  void listenPendingRequests() {
    _pendingSub?.cancel();
    _pendingSub = _db.pendingRequestsStream().listen((requests) {
      _pendingRequests = requests;
      notifyListeners();
    });
  }

  void listenMyRequests(String requesterId) {
    _myRequestsSub?.cancel();
    _myRequestsSub = _db.myRequestsStream(requesterId).listen((requests) {
      _myRequests = requests;
      notifyListeners();
    });
  }

  void listenMyHostings(String hosterId) {
    _myHostingsSub?.cancel();
    _myHostingsSub = _db.myHostingStream(hosterId).listen((requests) {
      _myHostings = requests;
      notifyListeners();
    });
  }

  // ── Create Request (Gorash / requester flow) ───────────────────────────────
  // agreedPriceEur is the EUR price the client has been shown for the menu item.
  // The Cloud Function validates this value against its own config before
  // creating the Stripe PaymentIntent.
  Future<bool> createRequesterRequest({
    required UserModel requester,
    required MenuItemModel menuItem,
    required String deliveryLocation,
    required String phone,
    required String note,
    required double agreedPriceEur,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      final requestId = await _fn.createRequest(
        flow: AppConstants.roleRequester,
        menuItemId: menuItem.id,
        deliveryLocation: deliveryLocation,
        recipientName: requester.name,
        agreedPriceEur: agreedPriceEur,
        recipientPhone: phone.isNotEmpty ? phone : null,
        note: note.isNotEmpty ? note : null,
      );

      // Build a local shell for navigation; the canonical document is in Firestore
      _lastCreatedRequest = RequestModel(
        id: requestId,
        requesterId: requester.uid,
        requesterName: requester.name,
        requesterPhone: phone.isNotEmpty ? phone : null,
        foodType: menuItem.name,
        message: note,
        deliveryLocation: deliveryLocation,
        status: AppConstants.requestPending,
        agreedPrice: agreedPriceEur,
        menuItemId: menuItem.id,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now()
            .add(const Duration(hours: AppConstants.requestExpiryHours)),
      );

      return true;
    } on Exception catch (e) {
      _error = _parseError(e, 'Failed to send request. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ── Create Request (Hoster-initiated flow) ─────────────────────────────────
  Future<bool> createHosterInitiatedRequest({
    required UserModel hoster,
    required MenuItemModel menuItem,
    required String recipientName,
    required String recipientPhone,
    required double agreedPriceEur,
    String? deliveryLocation,
    String? noteToMewahdi,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      final requestId = await _fn.createRequest(
        flow: AppConstants.roleHoster,
        menuItemId: menuItem.id,
        deliveryLocation: deliveryLocation ?? '',
        recipientName: recipientName,
        agreedPriceEur: agreedPriceEur,
        recipientPhone: recipientPhone.isNotEmpty ? recipientPhone : null,
        note: noteToMewahdi,
      );

      _lastCreatedRequest = RequestModel(
        id: requestId,
        requesterId: 'external',
        requesterName: recipientName,
        requesterPhone: recipientPhone.isNotEmpty ? recipientPhone : null,
        hosterId: hoster.uid,
        foodType: menuItem.name,
        message: noteToMewahdi ?? '',
        deliveryLocation: deliveryLocation ?? '',
        status: AppConstants.requestMatched,
        agreedPrice: agreedPriceEur,
        menuItemId: menuItem.id,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now()
            .add(const Duration(hours: AppConstants.requestExpiryHours)),
      );

      return true;
    } on Exception catch (e) {
      _error = _parseError(e, 'Failed to create hosting. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ── Claim Request (hoster) ─────────────────────────────────────────────────
  Future<bool> claimRequest({
    required String requestId,
    required String
        hosterId, // kept for signature compatibility; backend uses auth uid
    required String menuItemId,
    required double
        price, // kept for signature compatibility; backend ignores client price
  }) async {
    _setLoading(true);
    _clearError();

    try {
      await _fn.claimRequest(requestId: requestId, menuItemId: menuItemId);
      return true;
    } on Exception catch (e) {
      _error = _parseError(e, 'Failed to claim request.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ── Reassign Request (operations/admin) ────────────────────────────────────
  // This flows through setUserRole + claimRequest in a future operations screen.
  // For now: kept as a stub that delegates to declineRequest + re-open logic.
  Future<bool> reassignRequest({
    required String requestId,
    required String newHosterId,
  }) async {
    // Reassignment is handled server-side by declining and re-pending.
    // This client method is a placeholder; the operations screen should call
    // declineRequest on the current hoster's behalf then let a new hoster claim.
    _error = 'Reassignment must be handled by operations via the backend.';
    notifyListeners();
    return false;
  }

  // ── Status transitions — all routed through Cloud Functions ────────────────

  Future<void> dispatchRequest(String requestId) async {
    try {
      await _fn.dispatchRequest(requestId: requestId);
    } on Exception catch (e) {
      _error = _parseError(e, 'Failed to dispatch request.');
      notifyListeners();
    }
  }

  Future<void> markDelivered(String requestId) async {
    try {
      await _fn.markDelivered(requestId: requestId);
    } on Exception catch (e) {
      _error = _parseError(e, 'Failed to mark as delivered.');
      notifyListeners();
    }
  }

  Future<void> cancelRequest(String requestId) async {
    try {
      await _fn.cancelRequest(requestId: requestId);
    } on Exception catch (e) {
      _error = _parseError(e, 'Failed to cancel request.');
      notifyListeners();
    }
  }

  Future<void> declineRequest(String requestId) async {
    try {
      await _fn.declineRequest(requestId: requestId);
    } on Exception catch (e) {
      _error = _parseError(e, 'Failed to decline request.');
      notifyListeners();
    }
  }

  // markPaid() is intentionally removed.
  // The Stripe webhook (stripeWebhook Cloud Function) marks the request as paid
  // after verifying the payment with Stripe's signature. The client never does this.

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _pendingSub?.cancel();
    _myRequestsSub?.cancel();
    _myHostingsSub?.cancel();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }

  /// Extracts a user-facing message from a FirebaseFunctionsException or any
  /// other exception. The backend sends structured messages; we surface them.
  String _parseError(Exception e, String fallback) {
    // FirebaseFunctionsException exposes a message property.
    // We check the string representation to avoid importing the functions
    // package into the provider layer.
    final msg = e.toString();
    if (msg.contains('permission-denied')) {
      return 'You do not have permission to perform this action.';
    }
    if (msg.contains('failed-precondition')) {
      // Extract the backend message when available
      final match = RegExp(r'\[firebase_functions/failed-precondition\] (.+)$')
          .firstMatch(msg);
      if (match != null) return match.group(1) ?? fallback;
    }
    if (msg.contains('unauthenticated')) {
      return 'Please sign in to continue.';
    }
    if (msg.contains('not-found')) {
      return 'The requested item could not be found.';
    }
    return fallback;
  }
}

import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import '../models/user_model.dart';
import '../core/constants/app_constants.dart';
import '../models/restaurant_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Collection shortcuts ──────────────────────────────────────────────────
  CollectionReference get _users =>
      _db.collection(AppConstants.usersCollection);
  CollectionReference get _requests =>
      _db.collection(AppConstants.requestsCollection);
  CollectionReference get _payments =>
      _db.collection(AppConstants.paymentsCollection);
  CollectionReference get _menu => _db.collection(AppConstants.menuCollection);
  CollectionReference get _notifs =>
      _db.collection(AppConstants.notificationsCollection);
  CollectionReference get _restaurants =>
      _db.collection(AppConstants.restaurantsCollection);

  // ═══════════════════════════════════════════════════════════════════════════
  //  USERS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> createUser(UserModel user) async {
    await _users.doc(user.uid).set(user.toFirestore());
  }

  Future<UserModel?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  Future<UserModel?> getUserByUsername(String username) async {
    final snap =
        await _users.where('username', isEqualTo: username).limit(1).get();
    if (snap.docs.isEmpty) return null;
    return UserModel.fromFirestore(snap.docs.first);
  }

  Future<UserModel?> getUserByPhone(String phone) async {
    final snap = await _users.where('phone', isEqualTo: phone).limit(1).get();
    if (snap.docs.isEmpty) return null;
    return UserModel.fromFirestore(snap.docs.first);
  }

  Stream<UserModel?> userStream(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  Stream<List<RequestModel>> todayTerminalOrdersStream() {
    final now = DateTime.now();
    final startOfDay =
        Timestamp.fromDate(DateTime(now.year, now.month, now.day));
    return _requests
        .where('updated_at', isGreaterThanOrEqualTo: startOfDay)
        .where('status', whereIn: [
          AppConstants.requestDelivered,
          AppConstants.requestCancelled,
          AppConstants.requestDeclined,
          AppConstants.requestExpired,
        ])
        .orderBy('updated_at', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => RequestModel.fromFirestore(d)).toList());
  }

  Future<void> updateUser(String uid, Map<String, dynamic> fields) async {
    await _users.doc(uid).update(fields);
  }

  Future<void> updateVerificationStatus(
    String uid,
    String status, {
    String? imageUrl,
  }) async {
    final data = <String, dynamic>{
      'is_verified': status,
      'verification_timestamp': FieldValue.serverTimestamp(),
    };
    if (imageUrl != null) data['id_image_url'] = imageUrl;
    await _users.doc(uid).update(data);
  }

  Future<void> updateFcmToken(String uid, String token) async {
    await _users.doc(uid).update({'fcm_token': token});
  }

  Future<String> generateUniqueUsername(String displayName) async {
    final rng = Random();
    var base = displayName
        .trim()
        .split(' ')
        .first
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');

    if (base.length < 2) {
      base = 'mewahdi';
    }

    for (int attempt = 0; attempt < 10; attempt++) {
      final digits = (1000 + rng.nextInt(9000)).toString();
      final candidate = '${base}_$digits';
      final snap =
          await _users.where('username', isEqualTo: candidate).limit(1).get();
      if (snap.docs.isEmpty) return candidate;
    }
    final ts = DateTime.now().millisecondsSinceEpoch.toString().substring(7);
    return '${base}_$ts';
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  REQUESTS — existing
  // ═══════════════════════════════════════════════════════════════════════════

  Future<String> createRequest(RequestModel request) async {
    final doc = await _requests.add(request.toFirestore());
    return doc.id;
  }

  Stream<List<RequestModel>> pendingRequestsStream() {
    return _requests
        .where('status', isEqualTo: AppConstants.requestPending)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => RequestModel.fromFirestore(d)).toList());
  }

  Stream<List<RequestModel>> myRequestsStream(String requesterId) {
    return _requests
        .where('requester_id', isEqualTo: requesterId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => RequestModel.fromFirestore(d)).toList());
  }

  Stream<List<RequestModel>> myHostingStream(String hosterId) {
    return _requests
        .where('hoster_id', isEqualTo: hosterId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => RequestModel.fromFirestore(d)).toList());
  }

  // ── Single request stream — used by tracker screen ────────────────────────
  Stream<RequestModel?> requestStream(String requestId) {
    return _requests.doc(requestId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return RequestModel.fromFirestore(doc);
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  REQUESTS — Sprint 5 additions
  // ═══════════════════════════════════════════════════════════════════════════

  // ── All orders — for admin dashboard ─────────────────────────────────────
  Stream<List<RequestModel>> allOrdersStream() {
    return _requests
        .orderBy('created_at', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => RequestModel.fromFirestore(d)).toList());
  }

  // ── Orders this calendar month — for wire calculator ─────────────────────
  Stream<List<RequestModel>> ordersThisMonthStream() {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    return _requests
        .where('created_at',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
        .orderBy('created_at', descending: true)
        .limit(500)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => RequestModel.fromFirestore(d)).toList());
  }

  // ── Active orders for operations screen ──────────────────────────────────
  // Shows paid orders waiting to be dispatched + dispatched orders in transit
  Stream<List<RequestModel>> activeOperationsStream() {
    return _requests
        .where('status', whereIn: [
          AppConstants.requestPaid,
          AppConstants.requestDispatched,
        ])
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => RequestModel.fromFirestore(d)).toList());
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  STATUS UPDATES — existing
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> claimRequest(
    String requestId,
    String hosterId,
    String menuItemId,
    double price,
  ) async {
    await _requests.doc(requestId).update({
      'hoster_id': hosterId,
      'status': AppConstants.requestMatched,
      'menu_item_id': menuItemId,
      'agreed_price': price,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> reassignRequest(String requestId, String newHosterId) async {
    await _requests.doc(requestId).update({
      'hoster_id': newHosterId,
      'status': AppConstants.requestPending,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markRequestPaid(String requestId) async {
    await _requests.doc(requestId).update({
      'status': AppConstants.requestPaid,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markRequestDelivered(String requestId) async {
    await _requests.doc(requestId).update({
      'status': AppConstants.requestDelivered,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelRequest(String requestId) async {
    await _requests.doc(requestId).update({
      'status': AppConstants.requestCancelled,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> declineRequest(String requestId) async {
    await _requests.doc(requestId).update({
      'status': AppConstants.requestDeclined,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> expireRequest(String requestId) async {
    await _requests.doc(requestId).update({
      'status': AppConstants.requestExpired,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> dispatchRequest(String requestId) async {
    await _requests.doc(requestId).update({
      'status': AppConstants.requestDispatched,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PAYMENTS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<String> createPayment(PaymentModel payment) async {
    final doc = await _payments.add(payment.toFirestore());
    return doc.id;
  }

  Future<void> updatePaymentStatus(
    String paymentId,
    String status, {
    String? transactionId,
  }) async {
    final data = <String, dynamic>{'status': status};
    if (transactionId != null) data['transaction_id'] = transactionId;
    await _payments.doc(paymentId).update(data);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  MENU
  // ═══════════════════════════════════════════════════════════════════════════

  Stream<List<MenuItemModel>> menuStream() {
    return _menu.where('is_available', isEqualTo: true).snapshots().map(
        (snap) =>
            snap.docs.map((d) => MenuItemModel.fromFirestore(d)).toList());
  }

  Stream<List<MenuItemModel>> menuStreamByRestaurant(String restaurantId) {
    return _menu
        .where('restaurant_id', isEqualTo: restaurantId)
        .where('is_available', isEqualTo: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => MenuItemModel.fromFirestore(d)).toList());
  }

  Future<MenuItemModel?> getMenuItem(String id) async {
    final doc = await _menu.doc(id).get();
    if (!doc.exists) return null;
    return MenuItemModel.fromFirestore(doc);
  }

  Stream<List<RestaurantModel>> restaurantStream() {
    return _restaurants.snapshots().map((snap) =>
        snap.docs.map((d) => RestaurantModel.fromFirestore(d)).toList());
  }

  Future<void> seedRestaurantsAndMenu() async {
    final snap = await _restaurants.limit(1).get();
    if (snap.docs.isNotEmpty) return;
    // Seed data unchanged from original — omitted here for brevity.
    // Keep your existing seedRestaurantsAndMenu implementation.
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  NOTIFICATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  Stream<List<NotificationModel>> notificationsStream(String userId) {
    return _notifs
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .limit(30)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => NotificationModel.fromFirestore(d)).toList());
  }

  Future<void> markNotificationRead(String notifId) async {
    await _notifs.doc(notifId).update({'is_read': true});
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  ANALYTICS & AGGREGATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<Map<String, int>> getOrderStatusCounts() async {
    final statuses = [
      AppConstants.requestPending,
      AppConstants.requestPaid,
      AppConstants.requestDispatched,
      AppConstants.requestDelivered,
      AppConstants.requestDeclined,
    ];
    final counts = <String, int>{};
    await Future.wait(statuses.map((s) async {
      final agg = await _requests.where('status', isEqualTo: s).count().get();
      counts[s] = agg.count ?? 0;
    }));
    return counts;
  }

  Future<int> getMonthOrderCount() async {
    final startOfMonth = Timestamp.fromDate(
      DateTime(DateTime.now().year, DateTime.now().month, 1),
    );
    final agg = await _requests
        .where('created_at', isGreaterThanOrEqualTo: startOfMonth)
        .count()
        .get();
    return agg.count ?? 0;
  }
}

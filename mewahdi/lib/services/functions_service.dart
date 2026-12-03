import 'package:flutter/material.dart';
import '../models/models.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../core/constants/app_constants.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  REQUEST PROVIDER
// ═══════════════════════════════════════════════════════════════════════════════
class RequestProvider extends ChangeNotifier {
  final FirestoreService _db = FirestoreService();

  List<RequestModel> _pendingRequests = [];
  List<RequestModel> _myRequests = [];
  List<RequestModel> _myHostings = [];
  bool _isLoading = false;
  String? _error;

  List<RequestModel> get pendingRequests => _pendingRequests;
  List<RequestModel> get myRequests => _myRequests;
  List<RequestModel> get myHostings => _myHostings;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // ── Init ──────────────────────────────────────────────────────────────────
  void listenPendingRequests() {
    _db.pendingRequestsStream().listen((requests) {
      _pendingRequests = requests;
      notifyListeners();
    });
  }

  void listenMyRequests(String requesterId) {
    _db.myRequestsStream(requesterId).listen((requests) {
      _myRequests = requests;
      notifyListeners();
    });
  }

  void listenMyHostings(String hosterId) {
    _db.myHostingStream(hosterId).listen((requests) {
      _myHostings = requests;
      notifyListeners();
    });
  }

  // ── Create Request ────────────────────────────────────────────────────────
  Future<bool> createRequest({
    required UserModel requester,
    required String foodType,
    required String message,
    required String deliveryLocation,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final request = RequestModel(
          id: '',
          requesterId: requester.uid,
          requesterName: requester.name,
          foodType: foodType,
          message: message,
          deliveryLocation: deliveryLocation,
          status: AppConstants.requestPending,
          createdAt: DateTime.now(),
          expiresAt: DateTime.now());
      await _db.createRequest(request);
      return true;
    } catch (e) {
      _error = 'Failed to create request. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Claim Request (Hoster) ────────────────────────────────────────────────
  Future<bool> claimRequest({
    required String requestId,
    required String hosterId,
    required String menuItemId,
    required double price,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _db.claimRequest(requestId, hosterId, menuItemId, price);

      return true;
    } catch (e) {
      _error = 'Failed to claim request.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Mark Paid ─────────────────────────────────────────────────────────────
  Future<void> markPaid(String requestId) async {
    await _db.markRequestPaid(requestId);
  }

  Future<void> markDelivered(String requestId) async {
    await _db.markRequestDelivered(requestId);
  }

  Future<void> cancelRequest(String requestId) async {
    await _db.cancelRequest(requestId);
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  MENU PROVIDER
// ═══════════════════════════════════════════════════════════════════════════════
class MenuProvider extends ChangeNotifier {
  final List<MenuItemModel> _items = [];
  MenuItemModel? _selectedItem;
  String _selectedCategory = 'All';

  List<MenuItemModel> get items => _items;
  MenuItemModel? get selectedItem => _selectedItem;
  String get selectedCategory => _selectedCategory;

  List<MenuItemModel> get filteredItems {
    if (_selectedCategory == 'All') return _items;
    return _items.where((i) => i.category == _selectedCategory).toList();
  }

  List<String> get categories {
    final cats = {'All', ..._items.map((i) => i.category)};
    return cats.toList();
  }

  void selectItem(MenuItemModel item) {
    _selectedItem = item;
    notifyListeners();
  }

  void clearSelection() {
    _selectedItem = null;
    notifyListeners();
  }

  void setCategory(String cat) {
    _selectedCategory = cat;
    notifyListeners();
  }
}

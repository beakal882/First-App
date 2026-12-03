import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';
import '../services/currency_service.dart';
import '../models/restaurant_model.dart';

export '../models/restaurant_model.dart';

class MenuProvider extends ChangeNotifier {
  final FirestoreService _db = FirestoreService();
  final CurrencyService _currency = CurrencyService();

  static const List<RestaurantModel> _fallbackRestaurants = [];

  List<RestaurantModel> _restaurants = _fallbackRestaurants;
  List<MenuItemModel> _items = [];
  MenuItemModel? _selectedItem;
  String _selectedCategory = 'All';
  String? _selectedRestaurantId;
  double _exchangeRate = CurrencyService.fallbackRate;
  bool _isLoading = false;

  StreamSubscription<List<MenuItemModel>>? _menuSub;
  StreamSubscription<List<RestaurantModel>>? _restaurantSub;

  List<RestaurantModel> get restaurants => _restaurants;
  List<MenuItemModel> get items => _items;
  MenuItemModel? get selectedItem => _selectedItem;
  String get selectedCategory => _selectedCategory;
  String? get selectedRestaurantId => _selectedRestaurantId;
  bool get isLoading => _isLoading;

  List<MenuItemModel> get _restaurantItems {
    if (_selectedRestaurantId == null) return _items;
    return _items
        .where((i) => i.restaurantId == _selectedRestaurantId)
        .toList();
  }

  List<MenuItemModel> get filteredItems {
    if (_selectedCategory == 'All') return _restaurantItems;
    return _restaurantItems
        .where((i) => i.category == _selectedCategory)
        .toList();
  }

  List<String> get categories {
    final cats = {'All', ..._restaurantItems.map((i) => i.category)};
    return cats.toList();
  }

  void init() {
    if (_menuSub != null) return;
    _isLoading = true;
    notifyListeners();

    // Listen to ALL restaurants synced in Firestore
    _restaurantSub = _db.restaurantStream().listen(
      (remoteRestaurants) {
        if (remoteRestaurants.isNotEmpty) {
          _restaurants = remoteRestaurants;
          _selectedRestaurantId ??= _restaurants.first.id;
          notifyListeners();
        }
      },
      onError: (e) => debugPrint('Restaurant stream error: $e'),
    );

    // Listen to ALL menu items synced in Firestore
    _menuSub = _db.menuStream().listen(
      (items) {
        _items = items;
        if (_selectedRestaurantId == null && _restaurants.isNotEmpty) {
          _selectedRestaurantId = _restaurants.first.id;
        }
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('Menu stream error: $e');
        _isLoading = false;
        notifyListeners();
      },
    );

    _currency.fetchRate().then((rate) {
      _exchangeRate = rate;
      notifyListeners();
    }).catchError((e) {
      debugPrint('Currency rate fallback: $e');
    });
  }

  double convert(double etb) => _currency.convert(etb, _exchangeRate);
  String displayEur(double etb) => CurrencyService.formatEur(convert(etb));
  String displayEtb(double etb) => CurrencyService.formatEtb(etb);

  void setRestaurant(String restaurantId) {
    if (_selectedRestaurantId == restaurantId) return;
    _selectedRestaurantId = restaurantId;
    _selectedCategory = 'All';
    _selectedItem = null;
    notifyListeners();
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

  @override
  void dispose() {
    _menuSub?.cancel();
    _restaurantSub?.cancel();
    super.dispose();
  }
}

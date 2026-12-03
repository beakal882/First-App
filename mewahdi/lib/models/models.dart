import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';

class RequestModel {
  final String id;
  final String requesterId;
  final String requesterName;
  final String? requesterPhone;
  final String? hosterId;
  final String foodType;
  final String message;
  final String deliveryLocation;
  final String status;
  final double? agreedPrice;
  final String? menuItemId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? expiresAt;

  const RequestModel({
    required this.id,
    required this.requesterId,
    required this.requesterName,
    this.requesterPhone,
    this.hosterId,
    required this.foodType,
    required this.message,
    required this.deliveryLocation,
    required this.status,
    this.agreedPrice,
    this.menuItemId,
    required this.createdAt,
    this.updatedAt,
    required this.expiresAt,
  });

  factory RequestModel.fromFirestore(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return RequestModel(
      id: doc.id,
      requesterId: d['requester_id'] ?? '',
      requesterName: d['requester_name'] ?? '',
      requesterPhone: d['requester_phone'],
      hosterId: d['hoster_id'],
      foodType: d['food_type'] ?? '',
      message: d['message'] ?? '',
      deliveryLocation: d['delivery_location'] ?? '',
      status: d['status'] ?? AppConstants.requestPending,
      agreedPrice: (d['agreed_price'] as num?)?.toDouble(),
      menuItemId: d['menu_item_id'],
      createdAt: (d['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (d['updated_at'] as Timestamp?)?.toDate(),
      expiresAt: (d['expires_at'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'requester_id': requesterId,
        'requester_name': requesterName,
        'requester_phone': requesterPhone,
        'hoster_id': hosterId,
        'food_type': foodType,
        'message': message,
        'delivery_location': deliveryLocation,
        'status': status,
        'agreed_price': agreedPrice,
        'menu_item_id': menuItemId,
        'created_at': Timestamp.fromDate(createdAt),
        'updated_at': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
        'expires_at': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      };

  RequestModel copyWith({
    String? id,
    String? requesterPhone,
    String? hosterId,
    String? status,
    double? agreedPrice,
    String? menuItemId,
    DateTime? expiresAt,
  }) {
    return RequestModel(
      id: id ?? this.id,
      requesterId: requesterId,
      requesterName: requesterName,
      requesterPhone: requesterPhone ?? this.requesterPhone,
      hosterId: hosterId ?? this.hosterId,
      foodType: foodType,
      message: message,
      deliveryLocation: deliveryLocation,
      status: status ?? this.status,
      agreedPrice: agreedPrice ?? this.agreedPrice,
      menuItemId: menuItemId ?? this.menuItemId,
      expiresAt: expiresAt ?? this.expiresAt,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  bool get isPending => status == AppConstants.requestPending;
  bool get isMatched => status == AppConstants.requestMatched;
  bool get isPaid => status == AppConstants.requestPaid;
  bool get isDispatched => status == AppConstants.requestDispatched;
  bool get isDelivered => status == AppConstants.requestDelivered;
  bool get isCancelled => status == AppConstants.requestCancelled;
  bool get isDeclined => status == AppConstants.requestDeclined;
  bool get isExpired => status == AppConstants.requestExpired;

  bool get isActive => isPending || isMatched || isPaid || isDispatched;
  bool get isTerminal => isDelivered || isCancelled || isDeclined || isExpired;
}

class PaymentModel {
  final String id;
  final String requestId;
  final String requesterId;
  final String hosterId;
  final double amount;
  final String currency;
  final String status;
  final String? transactionId;
  final String paymentMethod;
  final DateTime createdAt;

  const PaymentModel({
    required this.id,
    required this.requestId,
    required this.requesterId,
    required this.hosterId,
    required this.amount,
    this.currency = 'EUR',
    required this.status,
    this.transactionId,
    this.paymentMethod = 'google_pay',
    required this.createdAt,
  });

  factory PaymentModel.fromFirestore(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return PaymentModel(
      id: doc.id,
      requestId: d['request_id'] ?? '',
      requesterId: d['requester_id'] ?? '',
      hosterId: d['hoster_id'] ?? '',
      amount: (d['amount'] as num?)?.toDouble() ?? 0.0,
      currency: d['currency'] ?? 'EUR',
      status: d['status'] ?? 'pending',
      transactionId: d['transaction_id'],
      paymentMethod: d['payment_method'] ?? 'google_pay',
      createdAt: (d['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'request_id': requestId,
        'requester_id': requesterId,
        'hoster_id': hosterId,
        'amount': amount,
        'currency': currency,
        'status': status,
        'transaction_id': transactionId,
        'payment_method': paymentMethod,
        'created_at': Timestamp.fromDate(createdAt),
      };
}

class MenuItemModel {
  final String id;
  final String name;
  final String description;
  final String category;
  final String? imageUrl;
  final bool isAvailable;
  final String restaurantId;
  final double priceEtb;
  final bool hasSpicyOption;
  final int maxSides;
  final Map<String, dynamic> options;

  const MenuItemModel({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.imageUrl,
    this.isAvailable = true,
    required this.restaurantId,
    required this.priceEtb,
    required this.hasSpicyOption,
    required this.maxSides,
    required this.options,
  });

  factory MenuItemModel.fromFirestore(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return MenuItemModel(
      id: doc.id,
      name: d['name'] ?? '',
      description: d['description'] ?? '',
      category: d['category'] ?? '',
      imageUrl: d['image_url'],
      isAvailable: d['is_available'] ?? true,
      restaurantId: d['restaurant_id'] ?? '',
      priceEtb: (d['price_etb'] as num?)?.toDouble() ?? 0.0,
      hasSpicyOption: d['has_spicy'] ?? false,
      maxSides: (d['max_sides'] as num?)?.toInt() ?? 0,
      options: Map<String, dynamic>.from(d['options'] ?? {}),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'description': description,
        'category': category,
        'image_url': imageUrl,
        'is_available': isAvailable,
        'restaurant_id': restaurantId,
        'price_etb': priceEtb,
        'has_spicy': hasSpicyOption,
        'max_sides': maxSides,
        'options': options,
      };
}

class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;
  final String? referenceId;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.referenceId,
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return NotificationModel(
      id: doc.id,
      userId: d['user_id'] ?? '',
      title: d['title'] ?? '',
      body: d['body'] ?? '',
      type: d['type'] ?? '',
      referenceId: d['reference_id'],
      isRead: d['is_read'] ?? false,
      createdAt: (d['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

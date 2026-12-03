import 'package:cloud_firestore/cloud_firestore.dart';

class RestaurantModel {
  final String id;
  final String name;
  final String description;
  final String cuisine;
  final String emoji;
  final String? imageUrl;
  final double rating;
  final int openHour;
  final int closeHour;
  final bool isFastingFriendly;
  final double minDeliveryKm;
  final double maxDeliveryKm;
  final double minDeliveryFeeEtb;
  final double maxDeliveryFeeEtb;

  const RestaurantModel({
    required this.id,
    required this.name,
    required this.description,
    required this.cuisine,
    required this.emoji,
    this.imageUrl,
    required this.rating,
    required this.openHour,
    required this.closeHour,
    required this.isFastingFriendly,
    this.minDeliveryKm = 3.0,
    this.maxDeliveryKm = 9.0,
    this.minDeliveryFeeEtb = 120.0,
    this.maxDeliveryFeeEtb = 300.0,
  });

  bool get isCurrentlyOpen {
    final eat = DateTime.now().toUtc().add(const Duration(hours: 3));
    return eat.hour >= openHour && eat.hour < closeHour;
  }

  String get openTimeDisplay => '${openHour.toString().padLeft(2, '0')}:00 AM'
      .replaceFirst('AM', openHour < 12 ? 'AM' : 'PM');

  String get closeTimeDisplay =>
      '${closeHour == 12 ? 12 : closeHour - 12}:00 PM';

  String get hoursDisplay => '${openHour.toString().padLeft(2, '0')}:00 – '
      '${closeHour.toString().padLeft(2, '0')}:00 EAT';

  String get deliveryFeeDisplay =>
      '${minDeliveryFeeEtb.toStringAsFixed(0)} ETB (${minDeliveryKm.toStringAsFixed(0)} km) '
      '– ${maxDeliveryFeeEtb.toStringAsFixed(0)} ETB (${maxDeliveryKm.toStringAsFixed(0)} km)';

  factory RestaurantModel.fromFirestore(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return RestaurantModel(
      id: doc.id,
      name: d['name'] ?? '',
      description: d['description'] ?? '',
      cuisine: d['cuisine'] ?? '',
      emoji: d['emoji'] ?? '',
      imageUrl: d['image_url'],
      rating: (d['rating'] as num?)?.toDouble() ?? 0.0,
      openHour: (d['open_hour'] as num?)?.toInt() ?? 9,
      closeHour: (d['close_hour'] as num?)?.toInt() ?? 21,
      isFastingFriendly: d['is_fasting_friendly'] ?? false,
      minDeliveryKm: (d['min_delivery_km'] as num?)?.toDouble() ?? 3.0,
      maxDeliveryKm: (d['max_delivery_km'] as num?)?.toDouble() ?? 9.0,
      minDeliveryFeeEtb:
          (d['min_delivery_fee_etb'] as num?)?.toDouble() ?? 120.0,
      maxDeliveryFeeEtb:
          (d['max_delivery_fee_etb'] as num?)?.toDouble() ?? 300.0,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'description': description,
        'cuisine': cuisine,
        'emoji': emoji,
        'image_url': imageUrl,
        'rating': rating,
        'open_hour': openHour,
        'close_hour': closeHour,
        'is_fasting_friendly': isFastingFriendly,
        'min_delivery_km': minDeliveryKm,
        'max_delivery_km': maxDeliveryKm,
        'min_delivery_fee_etb': minDeliveryFeeEtb,
        'max_delivery_fee_etb': maxDeliveryFeeEtb,
      };
}

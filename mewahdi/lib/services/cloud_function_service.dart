import 'package:cloud_functions/cloud_functions.dart';

class PaymentIntentResult {
  final String clientSecret;
  final String paymentIntentId;
  final PaymentBreakdown breakdown;

  const PaymentIntentResult({
    required this.clientSecret,
    required this.paymentIntentId,
    required this.breakdown,
  });

  factory PaymentIntentResult.fromMap(Map<String, dynamic> data) {
    return PaymentIntentResult(
      clientSecret: data['clientSecret'] as String,
      paymentIntentId: data['paymentIntentId'] as String,
      breakdown: PaymentBreakdown.fromMap(
        Map<String, dynamic>.from(data['breakdown'] as Map),
      ),
    );
  }
}

class PaymentBreakdown {
  final double agreedPrice;
  final double platformFee;
  final double processingFee;
  final double total;
  final String currency;

  const PaymentBreakdown({
    required this.agreedPrice,
    required this.platformFee,
    required this.processingFee,
    required this.total,
    required this.currency,
  });

  factory PaymentBreakdown.fromMap(Map<String, dynamic> data) {
    return PaymentBreakdown(
      agreedPrice: (data['agreedPrice'] as num).toDouble(),
      platformFee: (data['platformFee'] as num).toDouble(),
      processingFee: (data['processingFee'] as num).toDouble(),
      total: (data['total'] as num).toDouble(),
      currency: data['currency'] as String? ?? 'EUR',
    );
  }
}

class AdminSummary {
  final Map<String, int> statusCounts;
  final int totalOrders;
  final int monthOrderCount;
  final AdminFinancialSummary financial;

  const AdminSummary({
    required this.statusCounts,
    required this.totalOrders,
    required this.monthOrderCount,
    required this.financial,
  });

  factory AdminSummary.fromMap(Map<String, dynamic> data) {
    final rawCounts = Map<String, dynamic>.from(data['statusCounts'] as Map);
    final counts = rawCounts.map((k, v) => MapEntry(k, (v as num).toInt()));

    return AdminSummary(
      statusCounts: counts,
      totalOrders: (data['totalOrders'] as num).toInt(),
      monthOrderCount: (data['monthOrderCount'] as num).toInt(),
      financial: AdminFinancialSummary.fromMap(
        Map<String, dynamic>.from(data['financial'] as Map),
      ),
    );
  }
}

class AdminFinancialSummary {
  final double monthPlatformRevenue;
  final double monthFoodFloat;
  final double monthlyWireAmount;
  final double monthlyStripeFees;
  final double monthlyNetRevenue;
  final double ethiopianCoMonthlyCost;
  final double monthlyWireBuffer;
  final double foodCostPerOrderEur;

  const AdminFinancialSummary({
    required this.monthPlatformRevenue,
    required this.monthFoodFloat,
    required this.monthlyWireAmount,
    required this.monthlyStripeFees,
    required this.monthlyNetRevenue,
    required this.ethiopianCoMonthlyCost,
    required this.monthlyWireBuffer,
    required this.foodCostPerOrderEur,
  });

  factory AdminFinancialSummary.fromMap(Map<String, dynamic> data) {
    double d(String key) => (data[key] as num).toDouble();
    return AdminFinancialSummary(
      monthPlatformRevenue: d('monthPlatformRevenue'),
      monthFoodFloat: d('monthFoodFloat'),
      monthlyWireAmount: d('monthlyWireAmount'),
      monthlyStripeFees: d('monthlyStripeFees'),
      monthlyNetRevenue: d('monthlyNetRevenue'),
      ethiopianCoMonthlyCost: d('ethiopianCoMonthlyCost'),
      monthlyWireBuffer: d('monthlyWireBuffer'),
      foodCostPerOrderEur: d('foodCostPerOrderEur'),
    );
  }
}

class CloudFunctionService {
  final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(region: 'europe-west1');

  Future<Map<String, dynamic>> _call(
    String name,
    Map<String, dynamic> params,
  ) async {
    final callable = _functions.httpsCallable(name);
    final result = await callable.call(params);
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<String> createRequest({
    required String flow,
    required String menuItemId,
    required String deliveryLocation,
    required String recipientName,
    required double agreedPriceEur,
    String? hosterId,
    String? recipientPhone,
    String? note,
  }) async {
    final result = await _call('createRequest', {
      'flow': flow,
      'menuItemId': menuItemId,
      'deliveryLocation': deliveryLocation,
      'recipientName': recipientName,
      'agreedPriceEur': agreedPriceEur,
      if (hosterId != null) 'hosterId': hosterId,
      if (recipientPhone != null) 'recipientPhone': recipientPhone,
      if (note != null) 'note': note,
    });
    return result['requestId'] as String;
  }

  Future<void> claimRequest({
    required String requestId,
    required String menuItemId,
  }) async {
    await _call('claimRequest', {
      'requestId': requestId,
      'menuItemId': menuItemId,
    });
  }

  Future<PaymentIntentResult> createPaymentIntent({
    required String requestId,
  }) async {
    final result = await _call('createPaymentIntent', {
      'requestId': requestId,
    });
    return PaymentIntentResult.fromMap(result);
  }

  Future<void> dispatchRequest({required String requestId}) async {
    await _call('dispatchRequest', {'requestId': requestId});
  }

  Future<void> markDelivered({required String requestId}) async {
    await _call('markDelivered', {'requestId': requestId});
  }

  Future<void> cancelRequest({required String requestId}) async {
    await _call('cancelRequest', {'requestId': requestId});
  }

  Future<void> declineRequest({required String requestId}) async {
    await _call('declineRequest', {'requestId': requestId});
  }

  Future<AdminSummary> getAdminSummary() async {
    final result = await _call('getAdminSummary', {});
    return AdminSummary.fromMap(result);
  }

  Future<void> setUserRole({
    required String targetUid,
    required String role,
  }) async {
    await _call('setUserRole', {
      'targetUid': targetUid,
      'role': role,
    });
  }

  Future<void> updateVerificationStatus({
    required String targetUid,
    required String status,
    String? imageUrl,
  }) async {
    await _call('updateVerificationStatus', {
      'targetUid': targetUid,
      'status': status,
      if (imageUrl != null) 'imageUrl': imageUrl,
    });
  }

  Future<int> expireStaleRequests() async {
    final result = await _call('expireStaleRequests', {});
    return (result['expiredCount'] as num).toInt();
  }
}

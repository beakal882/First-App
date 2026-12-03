class AppConstants {
  // App Info
  static const String appName = 'Mewahdi';
  static const String appTagline = 'Host a meal for someone you love.';

  // Firebase Collections
  static const String usersCollection = 'users';
  static const String requestsCollection = 'requests';
  static const String paymentsCollection = 'payments';
  static const String notificationsCollection = 'notifications';
  static const String menuCollection = 'menu';
  static const String restaurantsCollection = 'restaurants';

  // Firebase Storage Paths
  static const String idImagesPath = 'id_verifications';
  static const String profileImagesPath = 'profile_images';

  // User Roles
  static const String roleRequester = 'requester';
  static const String roleHoster = 'hoster';
  static const String roleOperations = 'operations';
  static const String roleAdmin = 'admin';

  // Verification Status
  static const String verificationPending = 'pending';
  static const String verificationVerified = 'verified';
  static const String verificationRejected = 'rejected';

  // Request Status
  static const String requestPending = 'pending';
  static const String requestMatched = 'matched';
  static const String requestPaid = 'paid';
  static const String requestDispatched = 'dispatched';
  static const String requestDelivered = 'delivered';
  static const String requestCancelled = 'cancelled';
  static const String requestDeclined = 'declined';
  static const String requestCounterOffer = 'counter_offer';
  static const String requestExpired = 'expired';

  // Request Expiry
  static const int requestExpiryHours = 6;
  static const int requestExpiryWarningHours = 2;
  static const int requestExpiryUrgentMins = 30;

  // Max orders per delivery cycle
  static const int maxOrdersPerCycle = 8;

  // Payments Config
  static const String stripePublishableKey = 'pk_live_YOUR_PUBLISHABLE_KEY';
  static const String googlePayMerchantName = 'Mewahdi';
  static const String googlePayCountryCode = 'IT';
  static const String googlePayCurrency = 'EUR';

  static const String chapaCurrency = 'ETB';
  static const String chapaCallbackUrl = 'https://mewahdi.app/payment/callback';

  // Delivery Distance
  static const double deliveryDistanceMinKm = 3.0;
  static const double deliveryDistanceMaxKm = 9.0;

  // Courier Contact Numbers
  static const String courierPhone1 = '+251911000001';
  static const String courierPhone2 = '+251911000002';
  static const String courierPhone3 = '+251911000003';
  static const String courierPhone4 = '+251911000004';

  static const List<String> courierPhones = [
    courierPhone1,
    courierPhone2,
    courierPhone3,
    courierPhone4,
  ];

  // Durations
  static const Duration splashDuration = Duration(seconds: 3);
  static const Duration snackBarDuration = Duration(seconds: 3);
  static const Duration animationFast = Duration(milliseconds: 300);
  static const Duration animationNormal = Duration(milliseconds: 500);
  static const Duration animationSlow = Duration(milliseconds: 800);

  // Misc
  static const int maxRequestMessageLength = 200;
  static const double defaultPadding = 20.0;
  static const double cardRadius = 24.0;
  static const double buttonRadius = 20.0;
}

class AppRoutes {
  static const String splash = '/splash';
  static const String welcome = '/welcome';
  static const String signIn = '/sign-in';
  static const String signUp = '/sign-up';
  static const String forgotPassword = '/forgot-password';
  static const String emailVerification = '/email-verification';
  static const String verification = '/verification';
  static const String roleSelection = '/role-selection';
  static const String requesterHome = '/requester-home';
  static const String hosterHome = '/hoster-home';
  static const String menuSelection = '/menu-selection';
  static const String requestForm = '/request-form';
  static const String hostInitiate = '/host-initiate';
  static const String confirmOrder = '/confirm-order';
  static const String payment = '/payment';
  static const String tracking = '/tracking';
  static const String profile = '/profile';
  static const String loyalty = '/loyalty';
  static const String operationsHome = '/operations-home';
  static const String adminDashboard = '/admin-dashboard';
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/navigation/app_navigator.dart';
import 'providers/providers.dart';
import 'models/models.dart';

import 'screens/splash/splash_screen.dart';
import 'screens/welcome/welcome_screen.dart';
import 'screens/auth/auth_screens.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/auth/email_verification_screen.dart';
import 'screens/role_selection/role_selection_screen.dart';
import 'screens/requester/requester_screens.dart';
import 'screens/hoster/hoster_screens.dart';
import 'screens/tracking/tracking_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/verification/id_verification_screen.dart';
import 'screens/payment/payment_screen.dart';
import 'screens/operations/operations_screen.dart';
import 'screens/menu/menu_selection_screen.dart';
import 'screens/forms/form_screens.dart';
import 'screens/loyalty/loyalty_screen.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  ));

  await Firebase.initializeApp();

  // Keep Firestore fast and reliable on mobile networks worldwide
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
  );

  // Prevent App Check from freezing startup on devices without Play Services
  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleDeviceCheckProvider(),
    );
  } catch (e) {
    debugPrint('AppCheck skipped: $e');
  }

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const MewahdiApp());
}

class MewahdiApp extends StatelessWidget {
  const MewahdiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
        ChangeNotifierProvider(create: (_) => RequestProvider()),
        ChangeNotifierProvider(create: (_) => MenuProvider()),
        ChangeNotifierProvider(create: (_) => CurrencyProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        routes: {
          AppRoutes.splash: (_) => const SplashScreen(),
          AppRoutes.welcome: (_) => const WelcomeScreen(),
          AppRoutes.signIn: (_) => const SignInScreen(),
          AppRoutes.signUp: (_) => const SignUpScreen(),
          AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
          AppRoutes.emailVerification: (_) => const EmailVerificationScreen(),
          AppRoutes.roleSelection: (_) => const RoleSelectionScreen(),
          AppRoutes.requesterHome: (_) => const RequesterHomeScreen(),
          AppRoutes.hosterHome: (_) => const HosterHomeScreen(),
          AppRoutes.verification: (_) => const IdVerificationScreen(),
          AppRoutes.operationsHome: (_) => const OperationsScreen(),
          AppRoutes.adminDashboard: (_) => const AdminDashboardScreen(),
          AppRoutes.loyalty: (_) => const LoyaltyScreen(),
        },
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case AppRoutes.profile:
              return PageRouteBuilder(
                opaque: true,
                barrierColor: AppTheme.navy,
                pageBuilder: (context, animation, secondaryAnimation) =>
                    const ProfileScreen(),
                transitionsBuilder:
                    (context, animation, secondaryAnimation, child) {
                  const curve = Curves.easeOutQuart;
                  final slide = Tween<Offset>(
                    begin: const Offset(0.0, 0.05),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(parent: animation, curve: curve));
                  final fade = CurvedAnimation(
                    parent: animation,
                    curve: const Interval(0.0, 0.85, curve: Curves.easeOut),
                  );
                  return ColoredBox(
                    color: AppTheme.navy,
                    child: FadeTransition(
                      opacity: fade,
                      child: SlideTransition(
                        position: slide,
                        child: child,
                      ),
                    ),
                  );
                },
                transitionDuration: const Duration(milliseconds: 380),
                reverseTransitionDuration: const Duration(milliseconds: 300),
              );

            case AppRoutes.menuSelection:
              final isHosterFlow = settings.arguments as bool? ?? false;
              return _route(MenuSelectionScreen(isHosterFlow: isHosterFlow));

            case AppRoutes.payment:
              final request = settings.arguments as RequestModel?;
              if (request == null) return _route(const RequesterHomeScreen());
              return _route(PaymentScreen(request: request));

            case AppRoutes.tracking:
              final request = settings.arguments as RequestModel?;
              if (request == null) return _route(const RequesterHomeScreen());
              return _route(TrackingScreen(request: request));

            case AppRoutes.hostInitiate:
              final item = settings.arguments as MenuItemModel?;
              if (item == null) return _route(const HosterHomeScreen());
              return _route(HosterFormScreen(menuItem: item));

            case AppRoutes.requestForm:
              final args = settings.arguments as Map?;
              if (args == null) return _route(const RequesterHomeScreen());
              return _route(RequesterFormScreen(
                menuItem: args['menuItem'] as MenuItemModel,
                request: args['request'] as RequestModel?,
              ));

            default:
              return null;
          }
        },
        home: const AppEntry(),
      ),
    );
  }

  MaterialPageRoute _route(Widget screen) {
    return MaterialPageRoute(builder: (_) => screen);
  }
}

class AppEntry extends StatefulWidget {
  const AppEntry({super.key});

  @override
  State<AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<AppEntry> {
  AuthStatus? _lastStatus;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Clear navigation stack if the user signs out or loses verification
    if (_lastStatus == AuthStatus.authenticated &&
        (auth.status == AuthStatus.unauthenticated ||
            auth.status == AuthStatus.emailUnverified)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        navigatorKey.currentState?.popUntil((route) => route.isFirst);
      });
    }
    _lastStatus = auth.status;

    switch (auth.status) {
      case AuthStatus.loading:
        return const SplashScreen();
      case AuthStatus.emailUnverified:
        return const EmailVerificationScreen();
      case AuthStatus.unauthenticated:
        return const WelcomeScreen();
      case AuthStatus.authenticated:
        if (auth.user == null) return const WelcomeScreen();
        if (!auth.hasRole) return const RoleSelectionScreen();

        switch (auth.user!.role) {
          case AppConstants.roleAdmin:
            return const AdminDashboardScreen();
          case AppConstants.roleOperations:
            return const OperationsScreen();
          case AppConstants.roleHoster:
            return const HosterHomeScreen();
          default:
            return const RequesterHomeScreen();
        }
    }
  }
}

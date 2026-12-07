
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppConstants {
  AppConstants._();

  // =====================================================
  // APPLICATION
  // =====================================================

  static const String appName = 'X10 Shipping';
  static const String appVersion = '1.0.0';

  // =====================================================
  // API CONFIGURATION
  // =====================================================

  // Android Emulator:
  static const String baseUrl = 'http://localhost:8000/api/v1';

  // iOS Simulator:
  // static const String baseUrl = 'http://127.0.0.1:8000/api/v1';

  // Physical device:
  // static const String baseUrl = 'http://YOUR_PC_IP:8000/api/v1';

  static const Duration connectionTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // =====================================================
  // USER ROLES
  // =====================================================

  static const String customerRole = 'customer';

  // =====================================================
  // SECURE STORAGE
  // =====================================================

  static const FlutterSecureStorage storage =
      FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  // =====================================================
  // STORAGE KEYS
  // =====================================================

  static const String authTokenKey = 'auth_token';
  static const String userRoleKey = 'user_role';
  static const String customerUserKey = 'customer_user';
  static const String rememberMeKey = 'remember_me';
  static const String onboardingKey = 'onboarding_completed';

  // =====================================================
  // API HEADERS
  // =====================================================

  static const Map<String, String> defaultHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  // =====================================================
  // PAGINATION
  // =====================================================

  static const int defaultPageSize = 10;
  static const int maxPageSize = 50;

  // =====================================================
  // VALIDATION
  // =====================================================

  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 50;

  // =====================================================
  // CURRENCY
  // =====================================================

  static const String defaultCurrency = 'AED';
  static const String currencySymbol = 'AED';

  // =====================================================
  // SUPPORT
  // =====================================================

  static const String supportEmail = 'support@x10shipping.com';
}

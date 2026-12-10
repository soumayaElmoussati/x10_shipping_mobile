
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  late final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: AppConstants.connectionTimeout,
      receiveTimeout: AppConstants.receiveTimeout,
      headers: AppConstants.defaultHeaders,
    ),
  );


Future<Map<String, dynamic>> register({
  required String firstname,
  required String lastname,
  required String email,
  required String phone,
  required String address,
  required String city,
  required String password,
  required String passwordConfirmation,
}) async {
  try {
    final response = await _dio.post(
      '/auth/register',
      data: {
        'firstname': firstname,
        'lastname': lastname,
        'email': email.trim().toLowerCase(),
        'phone': phone,
        'address': address,
        'city': city,
        'password': password,
        'password_confirmation': passwordConfirmation,
        'terms_accepted': true,
      },
    );

    final responseData = response.data['data'];

    if (response.data['success'] != true ||
        responseData == null ||
        responseData['user'] == null) {
      throw Exception(
        response.data['message'] ?? 'Unable to create your account.',
      );
    }

    // Registration does not authenticate the customer.
    // No JWT is saved here.

    return Map<String, dynamic>.from(responseData['user']);

  } on DioException catch (e) {
    throw Exception(_getErrorMessage(e));
  }
}


  // =========================================================
  // CUSTOMER LOGIN
  // =========================================================

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {
          'email': email.trim().toLowerCase(),
          'password': password,
        },
      );

      final responseBody = response.data;

      if (responseBody is! Map ||
          responseBody['success'] != true) {
        throw Exception(
          responseBody is Map
              ? responseBody['message']?.toString() ??
                  'Unable to sign in.'
              : 'Invalid server response.',
        );
      }

      final responseData = responseBody['data'];

      if (responseData is! Map) {
        throw Exception('Invalid server response.');
      }

      final token = responseData['access_token']?.toString();
      final userData = responseData['user'];

      if (token == null || token.isEmpty || userData is! Map) {
        throw Exception('Invalid authentication response.');
      }

      final user = Map<String, dynamic>.from(userData);

      // Verify that the authenticated account is a customer.
      final roles = user['roles'];

      final isCustomer = roles is List &&
          roles.any((role) => role.toString() == 'customer');

      if (!isCustomer) {
        throw Exception(
          'This account is not authorized to access the customer application.',
        );
      }

      // Save JWT securely.
      await AppConstants.storage.write(
        key: AppConstants.authTokenKey,
        value: token,
      );

      // Save customer role.
      await AppConstants.storage.write(
        key: AppConstants.userRoleKey,
        value: AppConstants.customerRole,
      );

      // Save customer profile.
      await AppConstants.storage.write(
        key: AppConstants.customerUserKey,
        value: jsonEncode(user),
      );

      // Save remember-me preference.
      await AppConstants.storage.write(
        key: AppConstants.rememberMeKey,
        value: rememberMe.toString(),
      );

      return user;

    } on DioException catch (e) {
      throw Exception(_getErrorMessage(e));
    }
  }

  // =========================================================
  // FORGOT PASSWORD (OTP BY EMAIL)
  // =========================================================

  /// Step 1: sends a 6-digit code to the email. Returns seconds before resend.
  Future<int> forgotPassword({required String email}) async {
    try {
      final response = await _dio.post(
        '/auth/forgot-password',
        data: {'email': email.trim().toLowerCase()},
      );

      final data = response.data is Map ? response.data['data'] : null;

      return (data is Map ? data['resend_in'] : null) as int? ?? 60;
    } on DioException catch (e) {
      throw Exception(_getErrorMessage(e));
    }
  }

  /// Step 2: verifies the OTP. Returns the short-lived reset token.
  Future<String> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/verify-reset-otp',
        data: {
          'email': email.trim().toLowerCase(),
          'otp': otp,
        },
      );

      final data = response.data is Map ? response.data['data'] : null;
      final token = data is Map ? data['reset_token']?.toString() : null;

      if (token == null || token.isEmpty) {
        throw Exception('Invalid server response.');
      }

      return token;
    } on DioException catch (e) {
      throw Exception(_getErrorMessage(e));
    }
  }

  /// Step 3: sets the new password.
  Future<void> resetPassword({
    required String email,
    required String resetToken,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      await _dio.post(
        '/auth/reset-password',
        data: {
          'email': email.trim().toLowerCase(),
          'reset_token': resetToken,
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );
    } on DioException catch (e) {
      throw Exception(_getErrorMessage(e));
    }
  }

  // =========================================================
  // GET CURRENT CUSTOMER TOKEN
  // =========================================================

  Future<String?> getToken() async {
    return AppConstants.storage.read(
      key: AppConstants.authTokenKey,
    );
  }

  // =========================================================
  // GET STORED CUSTOMER PROFILE
  // =========================================================

  Future<Map<String, dynamic>?> getStoredUser() async {
    final userJson = await AppConstants.storage.read(
      key: AppConstants.customerUserKey,
    );

    if (userJson == null || userJson.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(userJson);

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  // =========================================================
  // CHECK AUTHENTICATION
  // =========================================================

  Future<bool> isAuthenticated() async {
    final token = await getToken();

    return token != null && token.isNotEmpty;
  }

  // =========================================================
  // LOGOUT
  // =========================================================

  Future<void> logout() async {
    final token = await getToken();

    if (token != null && token.isNotEmpty) {
      try {
        await _dio.post(
          '/auth/logout',
          options: Options(
            headers: {
              'Authorization': 'Bearer $token',
            },
          ),
        );
      } on DioException {
        // Clear local session even if the server is unavailable.
      }
    }

    await AppConstants.storage.delete(
      key: AppConstants.authTokenKey,
    );

    await AppConstants.storage.delete(
      key: AppConstants.userRoleKey,
    );

    await AppConstants.storage.delete(
      key: AppConstants.customerUserKey,
    );

    await AppConstants.storage.delete(
      key: AppConstants.rememberMeKey,
    );
  }

  // =========================================================
  // API ERROR HANDLING
  // =========================================================

  String _getErrorMessage(DioException error) {
    final response = error.response;
    final data = response?.data;

    if (data is Map) {
      final errors = data['errors'];

      if (errors is Map && errors.isNotEmpty) {
        final firstError = errors.values.first;

        if (firstError is List && firstError.isNotEmpty) {
          return firstError.first.toString();
        }
      }

      if (data['message'] != null) {
        return data['message'].toString();
      }
    }

    switch (response?.statusCode) {
      case 401:
        return 'Invalid email or password.';

      case 403:
        return 'Your account is not authorized to access this application.';

      case 422:
        return 'Please check your information and try again.';

      case 429:
        return 'Too many login attempts. Please try again later.';

      case 500:
        return 'Server error. Please try again later.';

      default:
        if (error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            error.type == DioExceptionType.connectionError) {
          return 'Unable to connect to the server. Please check your internet connection.';
        }

        return 'Something went wrong. Please try again.';
    }
  }
}

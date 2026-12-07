
import 'package:dio/dio.dart';

class ApiClient {
  ApiClient._();

  // Android emulator:
  static const String baseUrl = 'http://127.0.0.1:8000/api/v1';

  // For a physical device, replace 10.0.2.2 with your computer's LAN IP.
  // For iOS simulator, use http://127.0.0.1:8000/api/v1.

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );
}

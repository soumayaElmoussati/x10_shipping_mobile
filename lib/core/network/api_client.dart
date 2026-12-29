
import 'package:dio/dio.dart';

class ApiClient {
  ApiClient._();

  // Android emulator:
  static const String baseUrl = 'http://89.117.58.109/api/v1';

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

import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';
import '../models/dashboard_shipment.dart';

class DashboardService {
  DashboardService._();

  static final DashboardService instance = DashboardService._();

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: AppConstants.connectionTimeout,
      receiveTimeout: AppConstants.receiveTimeout,
      headers: AppConstants.defaultHeaders,
    ),
  );

  /// GET /dashboard
  Future<DashboardData> getDashboard() async {
    final token = await AppConstants.storage.read(
      key: AppConstants.authTokenKey,
    );

    if (token == null || token.isEmpty) {
      throw Exception('Your session has expired. Please login again.');
    }

    try {
      final response = await _dio.get(
        '/dashboard',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        ),
      );

      final body = response.data;

      if (body is! Map || body['success'] != true || body['data'] is! Map) {
        throw Exception('Invalid server response.');
      }

      return DashboardData.fromApi(Map<String, dynamic>.from(body['data']));
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('Your session has expired. Please login again.');
      }

      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw Exception(
          'Unable to connect to the server. Please check your connection.',
        );
      }

      throw Exception('Unable to load your dashboard. Please try again.');
    }
  }
}
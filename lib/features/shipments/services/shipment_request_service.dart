import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';

class ShipmentRequestService {
  ShipmentRequestService._();

  static final ShipmentRequestService instance =
      ShipmentRequestService._();

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: AppConstants.connectionTimeout,
      receiveTimeout: AppConstants.receiveTimeout,
      headers: AppConstants.defaultHeaders,
    ),
  );

  Future<Options> _authOptions() async {
    final token = await AppConstants.storage.read(
      key: AppConstants.authTokenKey,
    );

    if (token == null || token.isEmpty) {
      throw Exception('Your session has expired. Please login again.');
    }

    return Options(
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );
  }

  String _errorMessage(DioException error) {
    final data = error.response?.data;

    if (data is Map) {
      final errors = data['errors'];

      if (errors is Map) {
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }
        }
      }

      if (data['message'] != null) return data['message'].toString();
    }

    if (error.response?.statusCode == 401) {
      return 'Your session has expired. Please login again.';
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return 'Unable to connect to the server. Please check your connection.';
    }

    return 'Something went wrong. Please try again.';
  }

  /// POST /shipment-requests
  /// Returns the created request (status: new_request).
  Future<Map<String, dynamic>> createRequest(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _dio.post(
        '/shipment-requests',
        data: payload,
        options: await _authOptions(),
      );

      final body = response.data;

      if (body is! Map || body['success'] != true || body['data'] is! Map) {
        throw Exception(
          body is Map
              ? body['message']?.toString() ?? 'Unable to create request.'
              : 'Invalid server response.',
        );
      }

      return Map<String, dynamic>.from(body['data']);
    } on DioException catch (e) {
      throw Exception(_errorMessage(e));
    }
  }

  /// POST /shipment-requests/quote
  /// Price estimate (total only) shown before the request is sent.
  /// Returns null when it cannot be fetched: the estimate is optional and
  /// must never block the request.
  Future<Map<String, dynamic>?> getQuote(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _dio.post(
        '/shipment-requests/quote',
        data: payload,
        options: await _authOptions(),
      );

      final body = response.data;

      if (body is Map && body['success'] == true && body['data'] is Map) {
        return Map<String, dynamic>.from(body['data']);
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  /// GET /shipment-requests
  Future<List<Map<String, dynamic>>> getMyRequests({
    int page = 1,
    int perPage = 50,
    String? status,
    String? search,
  }) async {
    try {
      final response = await _dio.get(
        '/shipment-requests',
        queryParameters: {
          'page': page,
          'per_page': perPage,
          if (status != null) 'status': status,
          if (search != null && search.isNotEmpty) 'search': search,
        },
        options: await _authOptions(),
      );

      final data = response.data['data'];

      if (data is! List) return [];

      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    } on DioException catch (e) {
      throw Exception(_errorMessage(e));
    }
  }

  /// GET /shipment-requests/stats -> {total, new_request, assigned}
  Future<Map<String, int>> getStats() async {
    try {
      final response = await _dio.get(
        '/shipment-requests/stats',
        options: await _authOptions(),
      );

      final data = response.data['data'];

      int read(String key) =>
          data is Map ? (int.tryParse('${data[key]}') ?? 0) : 0;

      return {
        'total': read('total'),
        'new_request': read('new_request'),
        'assigned': read('assigned'),
      };
    } on DioException catch (e) {
      throw Exception(_errorMessage(e));
    }
  }
}
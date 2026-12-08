
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/constants/app_constants.dart';
import '../models/support_ticket.dart';

class SupportTicketService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {
        'Accept': 'application/json',
      },
    ),
  );

  final FlutterSecureStorage _storage =
      const FlutterSecureStorage();

  Future<Options> _authOptions() async {
    final token = await _storage.read(key: 'auth_token');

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
    final responseData = error.response?.data;

    if (responseData is Map) {
      if (responseData['errors'] is Map) {
        final errors = responseData['errors'] as Map;

        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }
        }
      }

      if (responseData['message'] != null) {
        return responseData['message'].toString();
      }
    }

    if (error.response?.statusCode == 401) {
      return 'Your session has expired. Please login again.';
    }

    return error.message ?? 'Something went wrong. Please try again.';
  }

  // ---------------------------------------------------------
  // GET MY TICKETS
  // GET /support/tickets
  // ---------------------------------------------------------

  Future<List<SupportTicket>> getMyTickets({
    int page = 1,
  }) async {
    try {
      final options = await _authOptions();

      final response = await _dio.get(
        '/support/tickets',
        queryParameters: {'page': page},
        options: options,
      );

      final responseData = response.data;

      if (responseData['success'] != true) {
        throw Exception(
          responseData['message'] ?? 'Unable to load tickets.',
        );
      }

      final List<dynamic> ticketsJson =
          responseData['data'] ?? [];

      return ticketsJson
          .map(
            (item) => SupportTicket.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList();
    } on DioException catch (error) {
      throw Exception(_errorMessage(error));
    }
  }

  // ---------------------------------------------------------
  // CREATE TICKET
  // POST /support/tickets
  // ---------------------------------------------------------

  Future<SupportTicket> createTicket({
    required String subject,
    required String category,
    required String priority,
    String? description,
    File? attachment,
  }) async {
    try {
      final options = await _authOptions();

      final Map<String, dynamic> formFields = {
        'subject': subject,
        'category': category,
        'priority': priority.toLowerCase(),
      };

      if (description != null && description.trim().isNotEmpty) {
        formFields['description'] = description.trim();
      }

      if (attachment != null) {
        formFields['attachment'] = await MultipartFile.fromFile(
          attachment.path,
          filename: attachment.path.split(Platform.pathSeparator).last,
        );
      }

      final formData = FormData.fromMap(formFields);

      final response = await _dio.post(
        '/support/tickets',
        data: formData,
        options: options,
      );

      final responseData = response.data;

      if (responseData['success'] != true) {
        throw Exception(
          responseData['message'] ?? 'Unable to create ticket.',
        );
      }

      return SupportTicket.fromJson(
        Map<String, dynamic>.from(responseData['data']),
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error));
    }
  }

  // ---------------------------------------------------------
  // TICKET DETAILS
  // GET /support/tickets/{reference}
  // ---------------------------------------------------------

  Future<SupportTicket> getTicketDetails(String reference) async {
    try {
      final options = await _authOptions();

      final response = await _dio.get(
        '/support/tickets/$reference',
        options: options,
      );

      final responseData = response.data;

      if (responseData['success'] != true) {
        throw Exception(
          responseData['message'] ?? 'Unable to load ticket details.',
        );
      }

      return SupportTicket.fromJson(
        Map<String, dynamic>.from(responseData['data']),
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error));
    }
  }
}

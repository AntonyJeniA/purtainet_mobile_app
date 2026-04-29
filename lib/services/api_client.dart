import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'api_client_io.dart' if (dart.library.js) 'api_client_web.dart';

/// Centralized API client with proper error handling and cookie support
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  late final ApiClientImpl _impl;

  factory ApiClient() => _instance;

  ApiClient._internal() {
    _impl = ApiClientImpl();
  }

  Dio get dio => _impl.dio;
  dynamic get cookieJar => _impl.cookieJar;

  /// Initialize persistent cookie storage (call this at app startup)
  Future<void> initPersistentCookies() async {
    await _impl.initPersistentJar();
    debugPrint('✅ Persistent cookie jar initialized');
  }

  /// Clear all cookies
  Future<void> clearCookies() async {
    await _impl.clearCookies();
  }

  /// Get cookies for a specific URI
  Future<List<dynamic>> getCookies([Uri? uri]) async {
    return await _impl.getCookies(uri);
  }

  /// Helper method to handle API responses consistently
  Future<Map<String, dynamic>> handleResponse(
    Future<Response> Function() apiCall,
  ) async {
    try {
      final response = await apiCall();

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.data is Map<String, dynamic>) {
          return response.data as Map<String, dynamic>;
        }
        return {'success': true, 'data': response.data};
      } else {
        return {
          'success': false,
          'message': 'Server returned status: ${response.statusCode}',
          'statusCode': response.statusCode,
        };
      }
    } on DioException catch (e) {
      return _handleDioException(e);
    } catch (e) {
      return {
        'success': false,
        'message': 'An unexpected error occurred: $e',
      };
    }
  }

  Map<String, dynamic> _handleDioException(DioException e) {
    String message;

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        message = 'Connection timeout. Please check your internet connection.';
      case DioExceptionType.sendTimeout:
        message = 'Send timeout. Please try again.';
      case DioExceptionType.receiveTimeout:
        message = 'Receive timeout. The server is taking too long to respond.';
      case DioExceptionType.badResponse:
        message = 'Server error: ${e.response?.statusCode}';
        if (e.response?.data is Map) {
          final data = e.response!.data as Map<String, dynamic>;
          message = data['message'] ?? message;
        }
      case DioExceptionType.cancel:
        message = 'Request was cancelled.';
      case DioExceptionType.connectionError:
        message =
            'Connection error. Please check your internet connection or CORS settings.';
      case DioExceptionType.badCertificate:
        message = 'SSL certificate error. The connection is not secure.';
      case DioExceptionType.unknown:
        message = 'Network error: ${e.message}';
    }

    return {
      'success': false,
      'message': message,
      'error': e.toString(),
    };
  }
}

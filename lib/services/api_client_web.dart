// Web implementation without cookie_jar/dio_cookie_manager
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'web_cookie_interceptor.dart';
import 'auth_interceptor.dart';

class ApiClientImpl {
  late final Dio dio;

  ApiClientImpl() {
    dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 60),
        validateStatus: (status) => status != null && status < 500,
        followRedirects: true,
        maxRedirects: 5,
        extra: {'withCredentials': true},
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
          'Accept-Language': 'en-US,en;q=0.9',
          'Accept-Encoding': 'gzip, deflate, br',
          'Connection': 'keep-alive',
          'Sec-Fetch-Dest': 'empty',
          'Sec-Fetch-Mode': 'cors',
          'Sec-Fetch-Site': 'same-origin',
        },
      ),
    );

    dio.interceptors.add(WebCookieInterceptor());
    debugPrint('Web mode: Using WebCookieInterceptor');

    dio.interceptors.add(AuthInterceptor());
    debugPrint('AuthInterceptor added');

    _addCommonInterceptors();
  }

  Future<void> initPersistentJar() async {
    // Persistence is handled by the browser on web
  }

  void _addCommonInterceptors() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          debugPrint('API Request: ${options.method} ${options.uri}');
          return handler.next(options);
        },
        onResponse: (response, handler) {
          debugPrint('API Response: ${response.statusCode}');
          return handler.next(response);
        },
        onError: (error, handler) {
          debugPrint('API Error: ${error.message}');
          return handler.next(error);
        },
      ),
    );

    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          request: true,
          requestHeader: true,
          requestBody: true,
          responseHeader: true,
          responseBody: true,
          error: true,
          logPrint: (obj) => debugPrint(obj.toString()),
        ),
      );
    }
  }

  Future<void> clearCookies() async {
    await WebCookieInterceptor.clearCookies();
  }

  Future<List<dynamic>> getCookies([Uri? uri]) async {
    return [];
  }

  dynamic get cookieJar => null;
}

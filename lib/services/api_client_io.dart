import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'auth_interceptor.dart';

class ApiClientImpl {
  late final Dio dio;
  late CookieJar cookieJar;

  ApiClientImpl() {
    cookieJar = CookieJar();

    dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 60),
        validateStatus: (status) => status != null && status < 500,
        followRedirects: true,
        maxRedirects: 5,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'User-Agent': 'PurtainetMobileApp/1.0 (Flutter)',
        },
      ),
    );

    // Add CookieManager for mobile/desktop
    dio.interceptors.add(CookieManager(cookieJar));
    debugPrint(
        '🍪 CookieManager added - cookies will be handled automatically');
    debugPrint('📱 Mobile mode: Cookie support enabled');

    // Add auth interceptor
    dio.interceptors.add(AuthInterceptor());
    debugPrint('🔐 AuthInterceptor added to handle authentication');

    _addCommonInterceptors();
  }

  /// Initialize persistent cookie jar
  Future<void> initPersistentJar() async {
    if (kIsWeb) return;

    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final path = '${appDocDir.path}/.cookies/';
      
      // Create directory if it doesn't exist
      final directory = Directory(path);
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      final persistJar = PersistCookieJar(
        storage: FileStorage(path),
      );
      
      // Update the cookieJar
      cookieJar = persistJar;
      
      // Replace the CookieManager in Dio interceptors
      for (var i = 0; i < dio.interceptors.length; i++) {
        if (dio.interceptors[i] is CookieManager) {
          dio.interceptors[i] = CookieManager(persistJar);
          debugPrint('🍪 Switch to PersistCookieJar successful');
          break;
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error initializing persistent cookie jar: $e');
    }
  }

  void _addCommonInterceptors() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Skip logging for get_profile_pic to reduce noise
          if (!options.uri.toString().contains('get_profile_pic')) {
            debugPrint('🌐 API Request: ${options.method} ${options.uri}');
            debugPrint('📤 Headers: ${options.headers}');
            if (options.data != null) {
              debugPrint('📦 Body: ${options.data}');
            }
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          // Skip logging for get_profile_pic to reduce noise
          if (!response.requestOptions.uri.toString().contains('get_profile_pic')) {
            debugPrint(
                '✅ API Response: ${response.statusCode} ${response.requestOptions.uri}');
            // debugPrint('📥 Data: ${response.data}'); // Truncated for brevity
          }
          return handler.next(response);
        },
        onError: (error, handler) {
          debugPrint('❌ API Error: ${error.message}');
          if (error.response != null) {
            debugPrint('📛 Status: ${error.response?.statusCode}');
          }
          return handler.next(error);
        },
      ),
    );

    // if (kDebugMode) {
    //   dio.interceptors.add(
    //     LogInterceptor(
    //       request: true,
    //       requestHeader: true,
    //       requestBody: false,
    //       responseHeader: true,
    //       responseBody: false,
    //       error: true,
    //       logPrint: (obj) => debugPrint(obj.toString()),
    //     ),
    //   );
    // }
  }

  Future<void> clearCookies() async {
    try {
      await cookieJar.deleteAll();
      debugPrint('🍪 All cookies cleared');
    } catch (e) {
      debugPrint('⚠️ Failed to clear cookies: $e');
    }
  }

  Future<List<Cookie>> getCookies([Uri? uri]) async {
    try {
      final targetUri = uri ?? Uri.parse('https://dev.purtainet.com');
      return await cookieJar.loadForRequest(targetUri);
    } catch (e) {
      debugPrint('⚠️ Failed to get cookies: $e');
      return [];
    }
  }
}

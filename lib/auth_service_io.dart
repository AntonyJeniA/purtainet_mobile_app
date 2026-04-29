// Mobile/Desktop auth service implementation
import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/material.dart';

class AuthServiceImpl {
  late final Dio dio;
  late final CookieJar cookieJar;

  AuthServiceImpl() {
    cookieJar = CookieJar();
    dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 60),
        validateStatus: (status) => status != null && status < 500,
        followRedirects: true,
        maxRedirects: 5,
      ),
    );

    dio.interceptors.add(CookieManager(cookieJar));
    debugPrint('🍪 Auth service: CookieManager initialized');
  }
}

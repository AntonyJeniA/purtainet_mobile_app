// Web auth service implementation
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class AuthServiceImpl {
  late final Dio dio;

  AuthServiceImpl() {
    dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 60),
        validateStatus: (status) => status != null && status < 500,
        followRedirects: true,
        maxRedirects: 5,
        extra: {'withCredentials': true},
      ),
    );

    debugPrint('🌐 Auth service: Web mode - cookies handled by browser');
  }

  dynamic get cookieJar => null;
}

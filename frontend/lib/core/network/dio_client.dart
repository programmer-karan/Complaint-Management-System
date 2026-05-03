import 'package:cms/core/network/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'dart:io' show Platform;

class DioClient {
  static final DioClient _instance = DioClient._internal();

  late final Dio dio;

  factory DioClient() => _instance;

  static String get _defaultBaseUrl {
    if (kIsWeb) return 'http://127.0.0.1:8000';
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:8000';
    } catch (_) {}
    return 'http://127.0.0.1:8000';
  }

  DioClient._internal() {
    dio = Dio(
      BaseOptions(
        // Set via --dart-define=API_BASE_URL=https://your.api.com
        baseUrl: const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: '',
        ).isEmpty ? _defaultBaseUrl : const String.fromEnvironment('API_BASE_URL'),
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        // Don't set Content-Type globally — Dio auto-sets it.
        // For JSON it defaults to application/json.
        // For FormData it auto-sets multipart/form-data with boundary.
      ),
    );
    _setupInterceptors();
  }

  void _setupInterceptors() {
    dio.interceptors.addAll([
      AuthInterceptor(),
      if (kDebugMode)
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          requestHeader: false,
        ),
    ]);
  }
}

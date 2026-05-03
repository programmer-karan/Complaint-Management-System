import 'package:cms/core/network/dio_client.dart';
import 'package:cms/core/network/result.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

class ApiService {
  final Dio _dio = DioClient().dio;
  final Map<String, CancelToken> _tokens = {};

  void cancel(String key) {
    _tokens[key]?.cancel('Cancelled');
    _tokens.remove(key);
  }

  Future<Result<T>> get<T>(
    String path,
    T Function(dynamic) parser, {
    String? cancelKey,
    Map<String, dynamic>? queryParameters,
  }) async {
    final token = _newToken(cancelKey);
    try {
      final res = await _dio.get(
        path,
        queryParameters: queryParameters,
        cancelToken: token,
      );
      return Success(parser(res.data));
    } on DioException catch (e) {
      return _mapError(e);
    } finally {
      _tokens.remove(cancelKey);
    }
  }

  /// [parser] is optional. When T is void, omit it.
  Future<Result<T>> post<T>(
    String path, {
    dynamic data,
    String? cancelKey,
    CancelToken? cancelToken,
    T Function(dynamic)? parser,
  }) async {
    final token = cancelToken ?? _newToken(cancelKey);
    try {
      final res = await _dio.post(path, data: data, cancelToken: token);
      if (parser != null) return Success(parser(res.data));
      // T == void: return Success with null cast — safe because caller typed void.
      return Success(null as T);
    } on DioException catch (e) {
      return _mapError(e);
    } finally {
      if (cancelToken == null) _tokens.remove(cancelKey);
    }
  }

  Future<Result<T>> patch<T>(
    String path, {
    dynamic data,
    String? cancelKey,
    T Function(dynamic)? parser,
  }) async {
    final token = _newToken(cancelKey);
    try {
      final res = await _dio.patch(path, data: data, cancelToken: token);
      if (parser != null) return Success(parser(res.data));
      // T == void: return Success with null cast
      return Success(null as T);
    } on DioException catch (e) {
      return _mapError(e);
    } finally {
      _tokens.remove(cancelKey);
    }
  }

  CancelToken _newToken(String? key) {
    final token = CancelToken();
    if (key != null) _tokens[key] = token;
    return token;
  }

  Result<T> _mapError<T>(DioException e) {
    if (CancelToken.isCancel(e)) return const Failure('Request cancelled');
    final status = e.response?.statusCode;
    
    // FastAPI returns 'detail', while some custom errors might use 'message'.
    final data = e.response?.data;
    String? msg;
    if (data is Map<String, dynamic>) {
      if (data.containsKey('detail')) {
        final detail = data['detail'];
        if (detail is String) {
          msg = detail;
        } else if (detail is List && detail.isNotEmpty) {
          // Validation error (422)
          final firstError = detail.first;
          if (firstError is Map && firstError.containsKey('msg')) {
            msg = firstError['msg'] as String;
          }
        }
      } else {
        msg = data['message'] as String?;
      }
    }

    return Failure(
      msg ?? 'Request failed (${e.type.name})',
      statusCode: status,
    );
  }
}

import 'package:cms/core/network/dio_client.dart';
import 'package:cms/core/storage/token_manager.dart';
import 'package:dio/dio.dart';

class AuthInterceptor extends Interceptor {
  bool _isRefreshing = false;

  /// Requests that arrived while a refresh was already in flight.
  final List<({RequestOptions options, ErrorInterceptorHandler handler})>
  _queue = [];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = TokenManager.accessToken;
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) {
      return handler.next(err);
    }

    final options = err.requestOptions;

    // Avoid infinite loop on the refresh endpoint itself.
    if (options.extra['_retry'] == true) {
      await TokenManager.clear();
      return handler.next(err);
    }

    if (_isRefreshing) {
      // Park this request; it will be retried once refresh completes.
      _queue.add((options: options, handler: handler));
      return;
    }

    _isRefreshing = true;

    try {
      final newToken = await _refreshAccessToken();

      // Drain the queue first.
      for (final pending in _queue) {
        pending.options.headers['Authorization'] = 'Bearer $newToken';
        pending.options.extra['_retry'] = true;
        try {
          final res = await DioClient().dio.fetch(pending.options);
          pending.handler.resolve(res);
        } catch (e) {
          pending.handler.next(err);
        }
      }
      _queue.clear();

      // Retry the original request.
      options.headers['Authorization'] = 'Bearer $newToken';
      options.extra['_retry'] = true;
      final response = await DioClient().dio.fetch(options);
      handler.resolve(response);
    } catch (_) {
      for (final pending in _queue) {
        pending.handler.next(err);
      }
      _queue.clear();
      await TokenManager.clear();
      handler.next(err);
    } finally {
      _isRefreshing = false;
    }
  }

  Future<String> _refreshAccessToken() async {
    final refreshToken = TokenManager.refreshToken;
    if (refreshToken == null) throw Exception('No refresh token');

    // Use a bare Dio instance to avoid re-triggering this interceptor.
    final dio = Dio(BaseOptions(baseUrl: DioClient().dio.options.baseUrl));

    final response = await dio.post(
      '/auth/refresh',
      data: {'refresh_token': refreshToken},
    );

    final newAccess = response.data['access_token'] as String;
    final newRefresh =
        response.data['refresh_token'] as String? ?? refreshToken;

    await TokenManager.setTokens(newAccess, newRefresh);
    return newAccess;
  }
}

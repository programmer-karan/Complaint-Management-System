import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cms/core/network/api_service.dart';
import 'package:cms/core/network/result.dart';

final adminApiProvider = Provider<AdminApi>((ref) {
  return AdminApi(ref.read(apiServiceProvider));
});

class AdminApi {
  final ApiService _api;

  AdminApi(this._api);

  Future<Result<List<Map<String, dynamic>>>> getUsers({String? role}) async {
    return _api.get<List<Map<String, dynamic>>>(
      '/admin/users${role != null ? '?role=$role' : ''}',
      (data) => List<Map<String, dynamic>>.from(data as List),
    );
  }

  Future<Result<Map<String, dynamic>>> createUser(Map<String, dynamic> data) async {
    return _api.post<Map<String, dynamic>>(
      '/admin/users',
      data: data,
      parser: (response) => response as Map<String, dynamic>,
    );
  }

  Future<Result<Map<String, dynamic>>> getStaffStats() async {
    return _api.get<Map<String, dynamic>>(
      '/admin/staff-stats',
      (data) => data as Map<String, dynamic>,
    );
  }

  Future<Result<Map<String, dynamic>>> updateUser(String userId, Map<String, dynamic> data) async {
    return _api.patch<Map<String, dynamic>>(
      '/admin/users/$userId',
      data: data,
      parser: (response) => response as Map<String, dynamic>,
    );
  }

  Future<Result<Map<String, dynamic>>> getAnalytics() async {
    return _api.get<Map<String, dynamic>>(
      '/admin/analytics',
      (data) => data as Map<String, dynamic>,
    );
  }
}

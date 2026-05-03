import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cms/core/network/api_service.dart';
import 'package:cms/core/network/result.dart';

final complaintApiProvider = Provider<ComplaintApi>((ref) {
  return ComplaintApi(ref.read(apiServiceProvider));
});

class ComplaintApi {
  final ApiService _api;

  ComplaintApi(this._api);

  Future<Result<List<String>>> uploadFiles(List<String> filePaths, {CancelToken? cancelToken}) async {
    final formData = FormData();
    for (final path in filePaths) {
      formData.files.add(
        MapEntry(
          'files',
          await MultipartFile.fromFile(path),
        ),
      );
    }
    return _api.post<List<String>>(
      '/upload/',
      data: formData,
      cancelKey: cancelToken != null ? null : 'upload_files',
      cancelToken: cancelToken,
      parser: (data) => List<String>.from(data['urls']),
    );
  }

  Future<Result<void>> createComplaint({
    required String title,
    required String description,
    required List<String> imageUrls,
    required List<String> fileUrls,
    String category = 'other',
    String priority = 'medium',
    bool isAnonymous = false,
    CancelToken? cancelToken,
  }) async {
    return _api.post<void>(
      '/complaints/',
      data: {
        'title': title,
        'description': description,
        'category': category,
        'priority': priority,
        'is_anonymous': isAnonymous,
        'images': imageUrls,
        'files': fileUrls,
      },
      cancelKey: cancelToken != null ? null : 'complaint_submit',
      cancelToken: cancelToken,
    );
  }

  Future<Result<List<Map<String, dynamic>>>> getComplaints() async {
    return _api.get<List<Map<String, dynamic>>>(
      '/complaints/',
      (data) => List<Map<String, dynamic>>.from(data as List),
    );
  }

  Future<Result<Map<String, dynamic>>> getComplaint(String id) async {
    return _api.get<Map<String, dynamic>>(
      '/complaints/$id',
      (data) => data as Map<String, dynamic>,
    );
  }

  Future<Result<Map<String, dynamic>>> updateComplaint(String id, Map<String, dynamic> data) async {
    return _api.patch<Map<String, dynamic>>(
      '/complaints/$id',
      data: data,
      parser: (response) => response as Map<String, dynamic>,
    );
  }

  Future<Result<List<Map<String, dynamic>>>> getMessages(String complaintId) async {
    return _api.get<List<Map<String, dynamic>>>(
      '/complaints/$complaintId/messages',
      (data) => List<Map<String, dynamic>>.from(data as List),
    );
  }

  Future<Result<Map<String, dynamic>>> sendMessage(String complaintId, String content, {String? attachmentUrl}) async {
    return _api.post<Map<String, dynamic>>(
      '/complaints/$complaintId/messages',
      data: {
        'content': content,
        if (attachmentUrl != null) 'attachment_url': attachmentUrl,
      },
      parser: (response) => response as Map<String, dynamic>,
    );
  }
}

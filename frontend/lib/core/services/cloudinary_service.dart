import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cms/core/utils/image_compressor.dart';
import 'package:cms/core/config/env.dart';

final cloudinaryServiceProvider = Provider<CloudinaryService>((ref) {
  return CloudinaryService(
    cloudName: const String.fromEnvironment('CLOUDINARY_CLOUD_NAME', defaultValue: Env.cloudinaryCloudName),
    uploadPreset: const String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET', defaultValue: Env.cloudinaryUploadPreset),
  );
});

class CloudinaryService {
  final String cloudName;
  final String uploadPreset;

  CloudinaryService({required this.cloudName, required this.uploadPreset});

  String get _imageUrl =>
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload';
  String get _fileUrl =>
      'https://api.cloudinary.com/v1_1/$cloudName/raw/upload';

  /// Upload multiple images. Compresses each before uploading.
  Future<List<String>> uploadImages(
    List<String> paths, {
    CancelToken? cancelToken,
    void Function(int current, int total)? onProgress,
  }) async {
    final urls = <String>[];

    for (int i = 0; i < paths.length; i++) {
      final url = await _uploadSingle(
        path: paths[i],
        endpoint: _imageUrl,
        compress: true,
        cancelToken: cancelToken,
      );
      urls.add(url);
      onProgress?.call(i + 1, paths.length);
    }

    return urls;
  }

  /// Upload raw files (PDFs, docs, etc.).
  Future<List<String>> uploadFiles(
    List<String> paths, {
    CancelToken? cancelToken,
    void Function(int current, int total)? onProgress,
  }) async {
    final urls = <String>[];

    for (int i = 0; i < paths.length; i++) {
      final url = await _uploadSingle(
        path: paths[i],
        endpoint: _fileUrl,
        compress: false,
        cancelToken: cancelToken,
      );
      urls.add(url);
      onProgress?.call(i + 1, paths.length);
    }

    return urls;
  }

  Future<String> _uploadSingle({
    required String path,
    required String endpoint,
    required bool compress,
    CancelToken? cancelToken,
  }) async {
    File file = File(path);

    if (compress) {
      file = await ImageCompressor.compress(file);
    }

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
      'upload_preset': uploadPreset,
    });

    final dio = Dio();
    final response = await dio.post(
      endpoint,
      data: formData,
      cancelToken: cancelToken,
    );

    final secureUrl = response.data['secure_url'] as String?;
    if (secureUrl == null) throw Exception('Cloudinary: missing secure_url');
    return secureUrl;
  }
}

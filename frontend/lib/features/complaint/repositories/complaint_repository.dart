import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cms/core/network/result.dart';
import 'package:cms/core/services/cloudinary_service.dart';
import 'complaint_api.dart';

final complaintRepositoryProvider = Provider<ComplaintRepository>((ref) {
  return ComplaintRepository(
    api: ref.read(complaintApiProvider),
    cloudinary: ref.read(cloudinaryServiceProvider),
  );
});

class ComplaintRepository {
  final ComplaintApi api;
  final CloudinaryService cloudinary; // Keep for DI, though we won't use it directly here

  ComplaintRepository({required this.api, required this.cloudinary});

  Future<Result<void>> createComplaint({
    required String title,
    required String description,
    required List<String> imagePaths,
    required List<String> filePaths,
    required CancelToken cancelToken,
    String category = 'other',
    String priority = 'medium',
    bool isAnonymous = false,
    void Function(int current, int total)? onProgress,
  }) async {
    try {
      List<String> uploadedImages = [];
      List<String> uploadedFiles = [];
      
      if (imagePaths.isNotEmpty) {
        final imageResult = await api.uploadFiles(imagePaths, cancelToken: cancelToken);
        if (imageResult is Success<List<String>>) {
          uploadedImages = imageResult.data;
        } else {
          return Failure((imageResult as Failure).message);
        }
      }

      if (filePaths.isNotEmpty) {
        final fileResult = await api.uploadFiles(filePaths, cancelToken: cancelToken);
        if (fileResult is Success<List<String>>) {
          uploadedFiles = fileResult.data;
        } else {
          return Failure((fileResult as Failure).message);
        }
      }

      return api.createComplaint(
        title: title,
        description: description,
        category: category,
        priority: priority,
        isAnonymous: isAnonymous,
        imageUrls: uploadedImages,
        fileUrls: uploadedFiles,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) return const Failure('Cancelled');
      return Failure('Network error: ${e.message}');
    } catch (e) {
      return Failure('Unexpected error: $e');
    }
  }
}

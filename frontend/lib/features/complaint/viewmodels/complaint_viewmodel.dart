import 'package:cms/core/network/result.dart';
import 'package:cms/features/complaint/repositories/complaint_repository.dart';
import 'package:cms/features/complaint/models/complaint_state.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final complaintViewModelProvider = NotifierProvider<ComplaintViewModel, ComplaintState>(
  ComplaintViewModel.new,
);

class ComplaintViewModel extends Notifier<ComplaintState> {
  CancelToken? _cancelToken;

  @override
  ComplaintState build() => const ComplaintState();

  void setTitle(String v) => state = state.copyWith(title: v);
  void setDescription(String v) => state = state.copyWith(description: v);
  void setCategory(String v) => state = state.copyWith(category: v);
  void setPriority(String v) => state = state.copyWith(priority: v);
  void setAnonymous(bool v) => state = state.copyWith(isAnonymous: v);

  void addImages(List<String> paths) {
    state = state.copyWith(imagePaths: [...state.imagePaths, ...paths]);
  }

  void removeImage(String path) {
    state = state.copyWith(
      imagePaths: state.imagePaths.where((p) => p != path).toList(),
    );
  }

  void addFiles(List<String> paths) {
    state = state.copyWith(filePaths: [...state.filePaths, ...paths]);
  }

  void removeFile(String path) {
    state = state.copyWith(
      filePaths: state.filePaths.where((p) => p != path).toList(),
    );
  }

  Future<void> submit() async {
    if (state.title.trim().isEmpty) {
      state = state.copyWith(error: 'Title is required');
      return;
    }

    _cancelToken = CancelToken();

    state = state.copyWith(
      status: (state.imagePaths.isNotEmpty || state.filePaths.isNotEmpty) 
          ? SubmitStatus.uploading 
          : SubmitStatus.submitting,
      clearError: true,
      uploadProgress: 0,
    );

    final result = await ref
        .read(complaintRepositoryProvider)
        .createComplaint(
          title: state.title.trim(),
          description: state.description.trim(),
          category: state.category,
          priority: state.priority,
          isAnonymous: state.isAnonymous,
          imagePaths: state.imagePaths,
          filePaths: state.filePaths,
          cancelToken: _cancelToken!,
          onProgress: (current, total) {
            if (total > 0) {
              state = state.copyWith(
                uploadProgress: current / total,
                status: current == total ? SubmitStatus.submitting : SubmitStatus.uploading,
              );
            }
          },
        );

    switch (result) {
      case Success():
        state = state.copyWith(
          status: SubmitStatus.success,
          uploadProgress: 1.0,
        );
      case Failure(:final message):
        state = state.copyWith(status: SubmitStatus.failure, error: message);
    }
  }

  void cancel() {
    _cancelToken?.cancel('User cancelled');
    state = state.copyWith(status: SubmitStatus.idle);
  }

  void reset() {
    _cancelToken?.cancel();
    state = const ComplaintState();
  }
}

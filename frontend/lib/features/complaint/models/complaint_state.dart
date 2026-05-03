enum SubmitStatus { idle, uploading, submitting, success, failure }

class ComplaintState {
  final String title;
  final String description;
  final String category;
  final String priority;
  final bool isAnonymous;
  final List<String> imagePaths;
  final List<String> filePaths;
  final SubmitStatus status;
  final String? error;
  final double uploadProgress;

  const ComplaintState({
    this.title = '',
    this.description = '',
    this.category = 'other',
    this.priority = 'medium',
    this.isAnonymous = false,
    this.imagePaths = const [],
    this.filePaths = const [],
    this.status = SubmitStatus.idle,
    this.error,
    this.uploadProgress = 0,
  });

  bool get isLoading =>
      status == SubmitStatus.uploading || status == SubmitStatus.submitting;

  ComplaintState copyWith({
    String? title,
    String? description,
    String? category,
    String? priority,
    bool? isAnonymous,
    List<String>? imagePaths,
    List<String>? filePaths,
    SubmitStatus? status,
    String? error,
    bool clearError = false,
    double? uploadProgress,
  }) {
    return ComplaintState(
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      imagePaths: imagePaths ?? this.imagePaths,
      filePaths: filePaths ?? this.filePaths,
      status: status ?? this.status,
      error: clearError ? null : error ?? this.error,
      uploadProgress: uploadProgress ?? this.uploadProgress,
    );
  }
}

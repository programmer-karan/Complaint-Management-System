import 'package:cms/features/complaint/repositories/complaint_api.dart';
import 'package:cms/core/network/result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';

class DashboardState {
  final int active;
  final int resolved;
  final List<Map<String, dynamic>> complaints;
  final bool isLoading;
  final String? error;

  const DashboardState({
    this.active = 0,
    this.resolved = 0,
    this.complaints = const [],
    this.isLoading = true,
    this.error,
  });

  DashboardState copyWith({
    int? active,
    int? resolved,
    List<Map<String, dynamic>>? complaints,
    bool? isLoading,
    String? error,
  }) {
    return DashboardState(
      active: active ?? this.active,
      resolved: resolved ?? this.resolved,
      complaints: complaints ?? this.complaints,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class DashboardViewmodel extends StateNotifier<DashboardState> {
  final ComplaintApi _api;
  final Ref _ref;

  DashboardViewmodel(this._api, this._ref) : super(const DashboardState()) {
    loadData();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);
    final result = await _api.getComplaints();

    switch (result) {
      case Success(:final data):
        final activeCount = data.where((c) => c['status'] != 'resolved').length;
        final resolvedCount = data.where((c) => c['status'] == 'resolved').length;
        
        // Take the top 3 most recent
        final recent = data.take(3).toList();

        state = state.copyWith(
          active: activeCount,
          resolved: resolvedCount,
          complaints: recent,
          isLoading: false,
        );
      case Failure(:final message, :final statusCode):
        if (statusCode == 401) {
          // Token expired or invalid, force logout
          _ref.read(authViewModelProvider.notifier).logout();
        }
        state = state.copyWith(error: message, isLoading: false);
    }
  }
}

final dashboardViewmodelProvider = StateNotifierProvider<DashboardViewmodel, DashboardState>((ref) {
  return DashboardViewmodel(ref.read(complaintApiProvider), ref);
});

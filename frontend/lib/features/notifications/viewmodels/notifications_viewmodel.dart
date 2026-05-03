import 'dart:async';
import 'package:cms/core/network/api_service.dart';
import 'package:cms/core/network/result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ── Model ──────────────────────────────────────────────────────────────────

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final String? complaintId;
  final DateTime createdAt;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    this.complaintId,
    required this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> j) => NotificationItem(
        id: j['id'] as String,
        title: j['title'] as String,
        message: j['message'] as String,
        type: j['type'] as String,
        isRead: j['is_read'] as bool,
        complaintId: j['complaint_id'] as String?,
        createdAt: DateTime.parse(j['created_at'] as String),
      );

  NotificationItem copyWith({bool? isRead}) => NotificationItem(
        id: id,
        title: title,
        message: message,
        type: type,
        isRead: isRead ?? this.isRead,
        complaintId: complaintId,
        createdAt: createdAt,
      );
}

// ── State ──────────────────────────────────────────────────────────────────

class NotificationsState {
  final List<NotificationItem> items;
  final int unreadCount;
  final bool isLoading;
  final String? error;

  const NotificationsState({
    this.items = const [],
    this.unreadCount = 0,
    this.isLoading = false,
    this.error,
  });

  NotificationsState copyWith({
    List<NotificationItem>? items,
    int? unreadCount,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      NotificationsState(
        items: items ?? this.items,
        unreadCount: unreadCount ?? this.unreadCount,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : error ?? this.error,
      );
}

// ── ViewModel ──────────────────────────────────────────────────────────────

class NotificationsViewModel extends StateNotifier<NotificationsState> {
  final ApiService _api;
  Timer? _pollTimer;

  NotificationsViewModel(this._api) : super(const NotificationsState()) {
    load();
    // Poll every 30 seconds for new notifications
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) => load());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _api.get<Map<String, dynamic>>(
      '/notifications/',
      (data) => Map<String, dynamic>.from(data as Map),
    );

    switch (result) {
      case Success(:final data):
        final list = (data['notifications'] as List)
            .map((e) => NotificationItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .where((n) => !n.isRead) // Filter out read notifications
            .toList();
        state = state.copyWith(
          items: list,
          unreadCount: data['unread_count'] as int? ?? 0,
          isLoading: false,
        );
      case Failure(:final message):
        state = state.copyWith(isLoading: false, error: message);
    }
  }

  Future<void> markRead(String id) async {
    await _api.post<void>('/notifications/$id/read');
    state = state.copyWith(
      // Remove the item entirely from the list
      items: state.items.where((n) => n.id != id).toList(),
      unreadCount: (state.unreadCount - 1).clamp(0, 999),
    );
  }

  Future<void> markAllRead() async {
    await _api.post<void>('/notifications/read-all');
    state = state.copyWith(
      // Clear the items list
      items: [],
      unreadCount: 0,
    );
  }
}

final notificationsViewModelProvider =
    StateNotifierProvider<NotificationsViewModel, NotificationsState>((ref) {
  return NotificationsViewModel(ref.read(apiServiceProvider));
});

/// Convenience: just the unread count badge
final unreadNotificationsCountProvider = Provider<int>((ref) {
  return ref.watch(notificationsViewModelProvider).unreadCount;
});

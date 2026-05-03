import 'dart:async';
import 'package:cms/core/network/api_service.dart';
import 'package:cms/core/network/result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ── Models ────────────────────────────────────────────────────────────────

class DirectMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String receiverName;
  final String content;
  final bool isRead;
  final DateTime createdAt;
  final bool isMine;

  const DirectMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.receiverName,
    required this.content,
    required this.isRead,
    required this.createdAt,
    required this.isMine,
  });

  factory DirectMessage.fromJson(Map<String, dynamic> j) => DirectMessage(
        id: j['id'] as String,
        senderId: j['sender_id'] as String,
        senderName: j['sender_name'] as String,
        receiverId: j['receiver_id'] as String,
        receiverName: j['receiver_name'] as String,
        content: j['content'] as String,
        isRead: j['is_read'] as bool,
        createdAt: DateTime.parse(j['created_at'] as String),
        isMine: j['is_mine'] as bool,
      );
}

class Conversation {
  final String userId;
  final String userName;
  final String userEmail;
  final String userRole;
  final String lastMessage;
  final DateTime lastMessageAt;
  final int unreadCount;

  const Conversation({
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.userRole,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unreadCount,
  });

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        userId: j['user_id'] as String,
        userName: j['user_name'] as String,
        userEmail: j['user_email'] as String,
        userRole: j['user_role'] as String,
        lastMessage: j['last_message'] as String,
        lastMessageAt: DateTime.parse(j['last_message_at'] as String),
        unreadCount: j['unread_count'] as int,
      );
}

// ── Conversations List State ────────────────────────────────────────────────

class ConversationsState {
  final List<Conversation> conversations;
  final bool isLoading;
  final String? error;

  const ConversationsState(
      {this.conversations = const [], this.isLoading = true, this.error});

  ConversationsState copyWith(
          {List<Conversation>? conversations, bool? isLoading, String? error}) =>
      ConversationsState(
        conversations: conversations ?? this.conversations,
        isLoading: isLoading ?? this.isLoading,
        error: error ?? this.error,
      );
}

class ConversationsViewModel extends StateNotifier<ConversationsState> {
  final ApiService _api;
  Timer? _pollTimer;

  ConversationsViewModel(this._api) : super(const ConversationsState()) {
    load();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) => load());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    final result = await _api.get<List<Map<String, dynamic>>>(
      '/chat/conversations',
      (data) => (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
    switch (result) {
      case Success(:final data):
        state = state.copyWith(
          conversations: data.map(Conversation.fromJson).toList(),
          isLoading: false,
        );
      case Failure(:final message):
        state = state.copyWith(isLoading: false, error: message);
    }
  }
}

final conversationsViewModelProvider =
    StateNotifierProvider.autoDispose<ConversationsViewModel, ConversationsState>((ref) {
  // Keep alive while the user is on a screen that watches this provider
  final link = ref.keepAlive();
  // Auto-close after 30 seconds of no listeners (user navigated away)
  Timer? timer;
  ref.onCancel(() {
    timer = Timer(const Duration(seconds: 30), () => link.close());
  });
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
  return ConversationsViewModel(ref.read(apiServiceProvider));
});

// ── Single Chat State ─────────────────────────────────────────────────────

class ChatState {
  final List<DirectMessage> messages;
  final bool isLoading;
  final bool isSending;
  final String? error;

  const ChatState(
      {this.messages = const [],
      this.isLoading = true,
      this.isSending = false,
      this.error});

  ChatState copyWith(
          {List<DirectMessage>? messages,
          bool? isLoading,
          bool? isSending,
          String? error}) =>
      ChatState(
        messages: messages ?? this.messages,
        isLoading: isLoading ?? this.isLoading,
        isSending: isSending ?? this.isSending,
        error: error ?? this.error,
      );
}

class ChatViewModel extends StateNotifier<ChatState> {
  final ApiService _api;
  final String otherUserId;
  Timer? _pollTimer;
  int _consecutiveErrors = 0;

  ChatViewModel(this._api, this.otherUserId) : super(const ChatState()) {
    load();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => load());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    final result = await _api.get<List<Map<String, dynamic>>>(
      '/chat/$otherUserId/messages',
      (data) => (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
    switch (result) {
      case Success(:final data):
        _consecutiveErrors = 0;
        state = state.copyWith(
          messages: data.map(DirectMessage.fromJson).toList(),
          isLoading: false,
        );
      case Failure(:final message):
        _consecutiveErrors++;
        state = state.copyWith(isLoading: false, error: message);
        // Stop polling after 3 consecutive failures to prevent log flooding
        if (_consecutiveErrors >= 3) {
          _pollTimer?.cancel();
          _pollTimer = null;
        }
    }
  }

  Future<void> send(String content) async {
    if (content.trim().isEmpty) return;
    state = state.copyWith(isSending: true);
    final result = await _api.post<Map<String, dynamic>>(
      '/chat/$otherUserId/messages',
      data: {'content': content.trim()},
      parser: (data) => Map<String, dynamic>.from(data as Map),
    );
    switch (result) {
      case Success(:final data):
        final msg = DirectMessage.fromJson(data);
        state = state.copyWith(
          messages: [...state.messages, msg],
          isSending: false,
        );
      case Failure():
        state = state.copyWith(isSending: false);
    }
  }
}

// Family provider: keyed by other user ID — autoDispose so timer stops
// when user navigates away from the chat screen.
final chatViewModelProvider =
    StateNotifierProvider.autoDispose.family<ChatViewModel, ChatState, String>(
  (ref, otherUserId) => ChatViewModel(ref.read(apiServiceProvider), otherUserId),
);

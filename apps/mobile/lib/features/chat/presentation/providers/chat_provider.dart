import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/chat_repository.dart';
import '../../domain/models/chat_message.dart';

final chatRepositoryProvider =
    Provider<ChatRepository>((ref) => ChatRepository());

class ChatState {
  final List<ChatMessage> messages;
  final String? sessionId;
  final bool isTyping;
  final String? error;

  const ChatState({
    this.messages = const [],
    this.sessionId,
    this.isTyping = false,
    this.error,
  });

  ChatState copyWith({
    List<ChatMessage>? messages,
    String? sessionId,
    bool? isTyping,
    String? error,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      sessionId: sessionId ?? this.sessionId,
      isTyping: isTyping ?? this.isTyping,
      error: error,
    );
  }

  bool get hasPendingConfirmation =>
      messages.isNotEmpty &&
      messages.last.isAssistant &&
      messages.last.requiresConfirmation;
}

class ChatNotifier extends StateNotifier<ChatState> {
  final ChatRepository _repository;
  final _uuid = const Uuid();

  ChatNotifier(this._repository, {String? initialSessionId})
      : super(ChatState(sessionId: initialSessionId)) {
    if (initialSessionId == null) {
      _addWelcomeMessage();
    }
  }

  void _addWelcomeMessage() {
    final welcome = ChatMessage(
      id: _uuid.v4(),
      role: MessageRole.assistant,
      content:
          'Bonjour ! Je suis votre assistant Nagaw 🤖\n\nJe peux vous aider à :\n• Créer des factures\n• Chercher vos clients\n• Consulter vos ventes\n\nQue puis-je faire pour vous ?',
      timestamp: DateTime.now(),
    );
    state = state.copyWith(messages: [welcome]);
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMessage = ChatMessage(
      id: _uuid.v4(),
      role: MessageRole.user,
      content: text.trim(),
      timestamp: DateTime.now(),
      status: MessageStatus.sending,
    );

    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isTyping: true,
      error: null,
    );

    try {
      final response = await _repository.sendMessage(
        message: text.trim(),
        sessionId: state.sessionId,
      );

      final updatedUser = userMessage.copyWith(status: MessageStatus.sent);
      final assistantMessage = ChatMessage(
        id: _uuid.v4(),
        role: MessageRole.assistant,
        content: response.reply,
        timestamp: DateTime.now(),
        requiresConfirmation: response.requiresConfirmation,
        intent: response.intent,
        pendingAction: response.pendingAction,
      );

      final updatedMessages = state.messages
          .map((m) => m.id == userMessage.id ? updatedUser : m)
          .toList();

      state = state.copyWith(
        messages: [...updatedMessages, assistantMessage],
        sessionId: response.sessionId,
        isTyping: false,
      );
    } catch (e) {
      final failedUser = userMessage.copyWith(status: MessageStatus.error);
      final updatedMessages = state.messages
          .map((m) => m.id == userMessage.id ? failedUser : m)
          .toList();
      state = state.copyWith(
        messages: updatedMessages,
        isTyping: false,
        error: 'Erreur réseau. Réessayez.',
      );
    }
  }

  Future<void> confirmAction() async {
    if (state.sessionId == null) return;

    state = state.copyWith(isTyping: true, error: null);
    try {
      final response = await _repository.confirmAction(state.sessionId!);
      final confirmMessage = ChatMessage(
        id: _uuid.v4(),
        role: MessageRole.user,
        content: 'OUI',
        timestamp: DateTime.now(),
      );
      final assistantMessage = ChatMessage(
        id: _uuid.v4(),
        role: MessageRole.assistant,
        content: response.reply,
        timestamp: DateTime.now(),
        intent: response.intent,
      );
      state = state.copyWith(
        messages: [...state.messages, confirmMessage, assistantMessage],
        isTyping: false,
      );
    } catch (e) {
      state = state.copyWith(isTyping: false, error: 'Erreur lors de la confirmation.');
    }
  }

  Future<void> cancelAction() async {
    await sendMessage('NON');
  }
}

final chatProvider =
    StateNotifierProvider.family<ChatNotifier, ChatState, String?>(
  (ref, sessionId) =>
      ChatNotifier(ref.read(chatRepositoryProvider), initialSessionId: sessionId),
);

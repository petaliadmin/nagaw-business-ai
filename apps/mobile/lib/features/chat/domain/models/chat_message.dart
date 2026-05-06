enum MessageRole { user, assistant }

enum MessageStatus { sending, sent, error }

class ChatMessage {
  final String id;
  final MessageRole role;
  final String content;
  final DateTime timestamp;
  final MessageStatus status;
  final bool requiresConfirmation;
  final String? intent;
  final Map<String, dynamic>? pendingAction;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.status = MessageStatus.sent,
    this.requiresConfirmation = false,
    this.intent,
    this.pendingAction,
  });

  ChatMessage copyWith({MessageStatus? status, String? content}) {
    return ChatMessage(
      id: id,
      role: role,
      content: content ?? this.content,
      timestamp: timestamp,
      status: status ?? this.status,
      requiresConfirmation: requiresConfirmation,
      intent: intent,
      pendingAction: pendingAction,
    );
  }

  bool get isUser => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;
}

import '../../../core/network/dio_client.dart';
import '../../../core/constants/api_endpoints.dart';

class ChatResponse {
  final String sessionId;
  final String reply;
  final String intent;
  final bool requiresConfirmation;
  final Map<String, dynamic>? pendingAction;
  final dynamic data;

  const ChatResponse({
    required this.sessionId,
    required this.reply,
    required this.intent,
    required this.requiresConfirmation,
    this.pendingAction,
    this.data,
  });

  factory ChatResponse.fromJson(Map<String, dynamic> json) {
    return ChatResponse(
      sessionId: json['sessionId'] as String? ?? '',
      reply: json['reply'] as String? ?? '',
      intent: json['intent'] as String? ?? 'unknown',
      requiresConfirmation: json['requiresConfirmation'] as bool? ?? false,
      pendingAction: json['pendingAction'] as Map<String, dynamic>?,
      data: json['data'],
    );
  }
}

class ChatRepository {
  final _dio = DioClient.instance.dio;

  Future<ChatResponse> sendMessage({
    required String message,
    String? sessionId,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.chatSendMessage,
      data: {
        'message': message,
        if (sessionId != null) 'sessionId': sessionId,
      },
    );
    return ChatResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ChatResponse> confirmAction(String sessionId) async {
    final response = await _dio.post(
      '${ApiEndpoints.chatSessions}/$sessionId/confirm',
    );
    return ChatResponse.fromJson(response.data as Map<String, dynamic>);
  }
}

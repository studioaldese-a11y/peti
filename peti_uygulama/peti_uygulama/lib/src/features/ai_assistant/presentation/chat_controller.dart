import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/chat_message.dart';
import '../data/ai_repository.dart';

class ChatState {
  final List<ChatMessage> messages;
  final bool isLoading;
  final List<String> suggestedQuestions;

  ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.suggestedQuestions = const [],
  });

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    List<String>? suggestedQuestions,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      suggestedQuestions: suggestedQuestions ?? this.suggestedQuestions,
    );
  }
}

class ChatController extends Notifier<ChatState> {
  static const _defaultSuggestions = [
    'Kedim için sağlıklı mama önerileri',
    'Tüy bakımı ipuçları',
    'Veteriner randevusu ne zaman almalıyım?',
  ];

  @override
  ChatState build() {
    return ChatState(
      messages: [
        ChatMessage(
          id: const Uuid().v4(),
          text:
              "Merhaba! Ben Peti AI. Patili dostunun sağlığı, beslenmesi veya günlük bakımıyla ilgili sana nasıl yardımcı olabilirim bugün?",
          isUser: false,
          timestamp: DateTime.now(),
        )
      ],
      suggestedQuestions: _defaultSuggestions,
    );
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMessage = ChatMessage(
      id: const Uuid().v4(),
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isLoading: true,
      suggestedQuestions: [],
    );

    try {
      final aiResponse =
          await ref.read(aiRepositoryProvider).sendMessageWithSuggestions(text);
      final aiMessage = ChatMessage(
        id: const Uuid().v4(),
        text: aiResponse.text,
        isUser: false,
        timestamp: DateTime.now(),
      );

      state = state.copyWith(
        messages: [...state.messages, aiMessage],
        isLoading: false,
        suggestedQuestions: aiResponse.suggestions.isNotEmpty
            ? aiResponse.suggestions
            : _defaultSuggestions,
      );
    } catch (e) {
      final errorMessage = ChatMessage(
        id: const Uuid().v4(),
        text:
            "Üzgünüm, şu anda bağlantı kurmakta sorun yaşıyorum. Lütfen tekrar deneyin.",
        isUser: false,
        timestamp: DateTime.now(),
      );
      state = state.copyWith(
        messages: [...state.messages, errorMessage],
        isLoading: false,
        suggestedQuestions: _defaultSuggestions,
      );
    }
  }

  void sendSuggestedQuestion(String question) {
    sendMessage(question);
  }
}

final chatProvider = NotifierProvider<ChatController, ChatState>(() {
  return ChatController();
});

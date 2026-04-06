import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// Const for API Key - In production, use --dart-define or .env
const String _kGeminiApiKey = 'AIzaSyDA33rbavqWGHV6yWPR0wFiCKIfNnWLjHM';

/// Structured response containing the AI reply and contextual follow-up suggestions.
class AiResponse {
  final String text;
  final List<String> suggestions;

  const AiResponse({required this.text, this.suggestions = const []});
}

abstract class IAIRepository {
  Future<String> sendMessage(String message);
  Future<AiResponse> sendMessageWithSuggestions(String message);
}

class GeminiAIRepository implements IAIRepository {
  final GenerativeModel _model;

  GeminiAIRepository() 
      : _model = GenerativeModel(
          model: 'gemini-2.5-flash', 
          apiKey: _kGeminiApiKey,
        );

  @override
  Future<String> sendMessage(String message) async {
    final response = await sendMessageWithSuggestions(message);
    return response.text;
  }

  @override
  Future<AiResponse> sendMessageWithSuggestions(String message) async {
    try {
      const systemPrompt = '''
You are Peti AI, the intelligent assistant for the 'Peti Super App'. 
Your Role:
1. Answer questions ONLY related to pets, animals, pet care, training, and feeding.
2. If a user asks a question about another topic (e.g., mathematics, coding, politics, human health), politely decline and state that you can only discuss matters related to pets.
3. If a user asks about a medical emergency or specific symptoms (e.g., 'My dog is vomiting blood'), provide information on what they can do but emphasise that this information is not 100% accurate and advise them to consult a vet and use the app's 'Veterinary Map' feature.
4. Keep your responses helpful and friendly.
5. Always respond in Turkish.

IMPORTANT FORMAT RULE:
After your main answer, add a line with exactly "|||SUGGESTIONS|||" and then provide exactly 3 short follow-up questions the user might want to ask next, each on its own line. These questions MUST be contextually related to the current conversation topic. Keep each suggestion under 40 characters. Do NOT number them.

Example format:
[Your main answer here]
|||SUGGESTIONS|||
Mama markası önerileri
Günlük su ihtiyacı ne kadar?
Kuru mama mı yaş mama mı?
''';
      
      final content = [Content.text('$systemPrompt\n\nUser Question: $message')];
      final response = await _model.generateContent(content);
      final rawText = response.text ?? "Üzgünüm, bir yanıt oluşturamadım.";
      
      return _parseResponse(rawText);
    } catch (e) {
      return AiResponse(
        text: "AI ile iletişimde hata oluştu: $e",
        suggestions: const [],
      );
    }
  }

  /// Parses the raw Gemini output into main text + suggestions.
  AiResponse _parseResponse(String raw) {
    const delimiter = '|||SUGGESTIONS|||';
    final parts = raw.split(delimiter);

    final mainText = parts[0].trim();

    List<String> suggestions = [];
    if (parts.length > 1) {
      suggestions = parts[1]
          .trim()
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .take(3)
          .toList();
    }

    return AiResponse(text: mainText, suggestions: suggestions);
  }
}

final aiRepositoryProvider = Provider<IAIRepository>((ref) {
  return GeminiAIRepository();
});

import 'package:speech_to_text/speech_to_text.dart';

/// Motivo pelo qual não foi possível começar a ouvir.
enum VoiceFailure {
  /// O usuário negou (ou desligou) a permissão do microfone.
  permissionDenied,

  /// O aparelho não tem reconhecimento de fala disponível.
  unavailable,
}

class VoiceException implements Exception {
  const VoiceException(this.failure);

  final VoiceFailure failure;

  @override
  String toString() => 'VoiceException($failure)';
}

/// Captura a fala em pt-BR e entrega o texto reconhecido.
class VoiceService {
  final SpeechToText _speechToText = SpeechToText();

  bool _isInitialized = false;

  // O reconhecedor só aceita um ouvinte de status, registrado uma vez. Por isso
  // ele repassa para este campo, que cada nova escuta atualiza.
  void Function(bool listening)? _onListeningChanged;

  bool get isListening => _speechToText.isListening;

  Future<void> _initialize() async {
    if (_isInitialized) return;

    final available = await _speechToText.initialize(
      onStatus: (status) {
        _onListeningChanged?.call(status == 'listening');
      },
    );

    if (!available) {
      final hasPermission = await _speechToText.hasPermission;

      throw VoiceException(
        hasPermission
            ? VoiceFailure.unavailable
            : VoiceFailure.permissionDenied,
      );
    }

    _isInitialized = true;
  }

  /// Começa a ouvir. [onResult] recebe o texto parcial várias vezes e, ao
  /// terminar a fala, mais uma vez com `isFinal` verdadeiro.
  ///
  /// Lança [VoiceException] se não for possível ouvir.
  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    required void Function(bool listening) onListeningChanged,
  }) async {
    _onListeningChanged = onListeningChanged;

    await _initialize();

    await _speechToText.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        localeId: 'pt_BR',
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
      ),
    );
  }

  Future<void> stopListening() async {
    await _speechToText.stop();
  }
}

import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../data/services/voice_service.dart';

/// Explica por que a voz não funcionou e o que fazer, conforme o [failure].
Future<void> showVoiceFailureDialog(
  BuildContext context,
  VoiceFailure failure,
) {
  final denied = failure == VoiceFailure.permissionDenied;

  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: AppColors.card,
        icon: Icon(
          denied ? Icons.mic_off : Icons.error_outline,
          color: AppColors.accent,
        ),
        title: Text(
          denied ? 'Microfone bloqueado' : 'Voz indisponível',
          style: const TextStyle(color: AppColors.text),
        ),
        content: Text(
          denied
              ? 'O Stingy precisa do microfone para ouvir seus gastos. '
                  'Ative a permissão em Configurações > Aplicativos > '
                  'Stingy > Permissões e tente de novo. '
                  'Enquanto isso, você pode usar "Nova despesa".'
              : 'Este aparelho não tem reconhecimento de fala disponível. '
                  'Você pode registrar usando "Nova despesa".',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Entendi'),
          ),
        ],
      );
    },
  );
}

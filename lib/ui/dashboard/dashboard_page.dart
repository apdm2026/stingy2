import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/category.dart';
import '../../data/models/category_total.dart';
import '../../data/models/expense.dart';
import '../../data/models/parsed_expense.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/expense_repository.dart';
import '../../data/services/background_voice_service.dart';
import '../../data/services/expense_parser.dart';
import '../../data/services/voice_service.dart';
import '../voice/expense_confirm_sheet.dart';
import '../voice/microphone_denied_dialog.dart';
import 'widgets/category_donut_chart.dart';
import 'widgets/quick_action.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, this.voiceService});

  final VoiceService? voiceService;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  double monthlyTotal = 0.0;
  List<Expense> recentExpenses = [];
  List<CategoryTotal> categoryExpenses = [];

  final ExpenseRepository expenseRepository = ExpenseRepository();
  final CategoryRepository categoryRepository = CategoryRepository();
  final BackgroundVoiceService backgroundVoiceService =
      BackgroundVoiceService();
  late final VoiceService voiceService = widget.voiceService ?? VoiceService();

  StreamSubscription<String>? _bgSubscription;
  String recognizedText = '';
  bool isListening = false;
  bool isBackgroundServiceActive = false;
  bool speechHandled = false;

  @override
  void initState() {
    super.initState();
    loadDashboard();
    _initBackgroundVoice();
  }

  @override
  void dispose() {
    _bgSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initBackgroundVoice() async {
    final running = await backgroundVoiceService.isServiceRunning();
    if (mounted) {
      setState(() => isBackgroundServiceActive = running);
    }

    _bgSubscription = backgroundVoiceService.transcriptsStream
        .listen(_saveFromBackgroundTranscript);

    final pending = await backgroundVoiceService.consumePendingTranscripts();
    for (final text in pending) {
      await _saveFromBackgroundTranscript(text);
    }
  }

  Future<void> _saveFromBackgroundTranscript(String text) async {
    if (text.trim().isEmpty) return;

    final categories = await categoryRepository.getAll();
    final parsed = const ExpenseParser().parse(text, categories: categories);

    if (parsed.amount == null || parsed.amount! <= 0) {
      if (mounted) {
        showMessage('Áudio recebido sem valor reconhecido: "$text"');
      }
      return;
    }

    await expenseRepository.create(
      Expense(
        amount: parsed.amount!,
        date: parsed.date,
        description:
            parsed.description.isEmpty ? 'Despesa por voz' : parsed.description,
        paymentMethod: parsed.paymentMethod,
        categoryId: parsed.category?.id,
      ),
    );

    await loadDashboard();
    if (mounted) {
      showMessage(
          'Despesa de ${formatCurrency(parsed.amount!)} registada via notificação.');
    }
  }

  Future<void> toggleBackgroundService(bool enable) async {
    if (enable) {
      final started = await backgroundVoiceService.startService();
      if (!mounted) return;
      setState(() => isBackgroundServiceActive = started);
      showMessage(
        started
            ? 'Notificação rápida ativada. Pode gravar mesmo com a app minimizada.'
            : 'Permita o acesso ao microfone e às notificações para ativar.',
      );
    } else {
      await backgroundVoiceService.stopService();
      if (!mounted) return;
      setState(() => isBackgroundServiceActive = false);
      showMessage('Modo em segundo plano desativado.');
    }
  }

  Future<void> loadDashboard() async {
    final total = await expenseRepository.getMonthTotal();
    final recent = await expenseRepository.getRecent();
    final byCategory = await expenseRepository.getMonthTotalsByCategory();

    if (!mounted) return;
    setState(() {
      monthlyTotal = total;
      recentExpenses = recent;
      categoryExpenses = byCategory;
    });
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> toggleVoiceRecognition() async {
    if (isListening) {
      await voiceService.stopListening();
      return;
    }

    speechHandled = false;
    setState(() => recognizedText = '');

    try {
      await voiceService.startListening(
        onResult: (text, isFinal) {
          if (!mounted) return;
          setState(() => recognizedText = text);
          if (isFinal) handleSpeech(text);
        },
        onListeningChanged: (listening) {
          if (!mounted) return;
          setState(() => isListening = listening);
          if (!listening) handleListeningEnded();
        },
      );
    } on VoiceException catch (error) {
      if (!mounted) return;
      await showVoiceFailureDialog(context, error.failure);
    } catch (error) {
      if (!mounted) return;
      showMessage('Erro ao iniciar o microfone: $error');
    }
  }

  void handleListeningEnded() {
    if (speechHandled) return;
    if (recognizedText.trim().isEmpty) {
      speechHandled = true;
      showMessage(
          'Não consegui ouvir. Toque em "Registrar voz" e tente de novo.');
      return;
    }
    handleSpeech(recognizedText);
  }

  Future<void> handleSpeech(String text) async {
    if (speechHandled) return;
    speechHandled = true;
    if (text.trim().isEmpty) return;

    final categories = await categoryRepository.getAll();
    final parsed = const ExpenseParser().parse(text, categories: categories);
    await confirmAndSave(parsed, categories, transcript: text);
  }

  Future<void> addExpenseManually() async {
    final categories = await categoryRepository.getAll();
    await confirmAndSave(ParsedExpense(date: DateTime.now()), categories);
  }

  Future<void> confirmAndSave(
    ParsedExpense initial,
    List<Category> categories, {
    String? transcript,
  }) async {
    if (!mounted) return;

    final expense = await showModalBottomSheet<Expense>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.card,
      builder: (_) => ExpenseConfirmSheet(
        initial: initial,
        categories: categories,
        transcript: transcript,
      ),
    );

    if (!mounted) return;
    setState(() => recognizedText = '');
    if (expense == null) return;

    await expenseRepository.create(expense);
    if (!mounted) return;

    showMessage('Despesa de ${formatCurrency(expense.amount)} salva.');
    await loadDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: loadDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STINGY',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Resumo financeiro',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.accent.withValues(alpha: 0.14),
                  child: const Icon(Icons.account_balance_wallet_outlined,
                      color: AppColors.accent),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Cartão principal modernizado
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.card,
                    AppColors.accent.withValues(alpha: 0.10),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total gasto neste mês',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatCurrency(monthlyTotal),
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 16,
                        color: AppColors.accent.withValues(alpha: 0.9),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${recentExpenses.length} movimentações recentes',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Controlo do modo em segundo plano
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isBackgroundServiceActive
                      ? AppColors.accent.withValues(alpha: 0.5)
                      : Colors.white10,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.notifications_active_outlined,
                    color: isBackgroundServiceActive
                        ? AppColors.accent
                        : Colors.white54,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gravação na notificação',
                          style: TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Grave e envie gastos com a app minimizada',
                          style: TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: isBackgroundServiceActive,
                    activeColor: AppColors.accent,
                    onChanged: toggleBackgroundService,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            Row(
              children: [
                Expanded(
                  child: QuickAction(
                    icon: Icons.add_circle_outline,
                    title: 'Nova despesa',
                    onTap: addExpenseManually,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: QuickAction(
                    icon: isListening
                        ? Icons.stop_circle_outlined
                        : Icons.mic_none,
                    title: isListening ? 'Parar escuta' : 'Registrar voz',
                    onTap: toggleVoiceRecognition,
                  ),
                ),
              ],
            ),

            if (isListening || recognizedText.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.accent),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.mic, color: AppColors.accent, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        recognizedText.isNotEmpty
                            ? '"$recognizedText"'
                            : 'Ouvindo... fale sua despesa agora',
                        style: const TextStyle(color: AppColors.text),
                      ),
                    ),
                    if (isListening)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accent,
                        ),
                      ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 26),
            const Text(
              'Gastos por categoria',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white10),
              ),
              child: CategoryDonutChart(data: categoryExpenses),
            ),

            const SizedBox(height: 26),
            const Text(
              'Últimas movimentações',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white10),
              ),
              child: recentExpenses.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'Nenhuma despesa registrada ainda.',
                          style: TextStyle(color: Colors.white60),
                        ),
                      ),
                    )
                  : Column(
                      children: recentExpenses.map((expense) {
                        return ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 6),
                          leading: CircleAvatar(
                            backgroundColor:
                                AppColors.accent.withValues(alpha: 0.16),
                            child: const Icon(
                              Icons.receipt_long,
                              color: AppColors.accent,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            expense.description ?? 'Despesa',
                            style: const TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            '${expense.categoryName ?? 'Sem categoria'} • ${formatDate(expense.date)}',
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 12),
                          ),
                          trailing: Text(
                            formatCurrency(expense.amount),
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

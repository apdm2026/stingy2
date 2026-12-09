import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/category.dart';
import '../../data/models/expense.dart';
import '../../data/models/parsed_expense.dart';
import '../../data/models/payment_method.dart';

/// Folha para conferir e ajustar uma despesa antes de salvar.
///
/// Serve para o que foi entendido da fala ([transcript] preenchido) e também
/// para um lançamento manual rápido (sem [transcript]). Fecha devolvendo a
/// [Expense] pronta para salvar, ou nulo se o usuário cancelar.
class ExpenseConfirmSheet extends StatefulWidget {
  const ExpenseConfirmSheet({
    super.key,
    required this.initial,
    required this.categories,
    this.transcript,
  });

  final ParsedExpense initial;
  final List<Category> categories;

  /// O que o usuário disse. Nulo no lançamento manual.
  final String? transcript;

  @override
  State<ExpenseConfirmSheet> createState() => _ExpenseConfirmSheetState();
}

class _ExpenseConfirmSheetState extends State<ExpenseConfirmSheet> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController amountController;
  late final TextEditingController descriptionController;

  late int? categoryId;
  late String? paymentMethod;
  late DateTime date;

  @override
  void initState() {
    super.initState();

    final initial = widget.initial;

    amountController = TextEditingController(
      text: initial.amount == null
          ? ''
          : initial.amount!.toStringAsFixed(2).replaceAll('.', ','),
    );
    descriptionController = TextEditingController(text: initial.description);
    categoryId = initial.category?.id;
    paymentMethod = initial.paymentMethod;
    date = initial.date;
  }

  @override
  void dispose() {
    amountController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  String? validateAmount(String? value) {
    final amount = parseCurrencyInput(value ?? '');

    if (amount == null) return 'Informe o valor da despesa';
    if (amount <= 0) return 'O valor precisa ser maior que zero';

    return null;
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        date = picked;
      });
    }
  }

  void save() {
    if (!(formKey.currentState?.validate() ?? false)) return;

    final description = descriptionController.text.trim();

    Navigator.pop(
      context,
      Expense(
        amount: parseCurrencyInput(amountController.text)!,
        date: date,
        description: description.isEmpty ? null : description,
        paymentMethod: paymentMethod,
        categoryId: categoryId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transcript = widget.transcript;
    final missingAmount = transcript != null && widget.initial.amount == null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        4,
        22,
        22 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                transcript == null ? 'Nova despesa' : 'Confirme a despesa',
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (transcript != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.mic, color: AppColors.accent, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '"$transcript"',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (missingAmount) ...[
                const SizedBox(height: 10),
                const Text(
                  'Não entendi o valor. Preencha abaixo.',
                  style: TextStyle(color: Colors.orangeAccent, fontSize: 13),
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: amountController,
                autofocus: widget.initial.amount == null,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(color: AppColors.text),
                decoration: const InputDecoration(labelText: 'Valor (R\$)'),
                validator: validateAmount,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: descriptionController,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(color: AppColors.text),
                decoration: const InputDecoration(labelText: 'Descrição'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: categoryId,
                dropdownColor: AppColors.card,
                decoration: const InputDecoration(labelText: 'Categoria'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Sem categoria'),
                  ),
                  for (final category in widget.categories)
                    DropdownMenuItem<int?>(
                      value: category.id,
                      child: Text(category.name),
                    ),
                ],
                onChanged: (value) {
                  setState(() {
                    categoryId = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: paymentMethod,
                dropdownColor: AppColors.card,
                decoration: const InputDecoration(
                  labelText: 'Forma de pagamento',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Não informado'),
                  ),
                  for (final method in PaymentMethods.all)
                    DropdownMenuItem<String?>(
                      value: method,
                      child: Text(method),
                    ),
                ],
                onChanged: (value) {
                  setState(() {
                    paymentMethod = value;
                  });
                },
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: pickDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(formatDate(date)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: save,
                      child: const Text('Salvar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/category.dart';
import '../../data/models/expense.dart';
import '../../data/models/payment_method.dart';

/// Formulário de despesa. Fecha devolvendo a despesa preenchida, ou nulo se
/// o usuário cancelar. Quem chama é responsável por salvar.
class ExpenseFormDialog extends StatefulWidget {
  const ExpenseFormDialog({super.key, this.expense, required this.categories});

  /// Despesa em edição; nulo para cadastrar uma nova.
  final Expense? expense;
  final List<Category> categories;

  @override
  State<ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends State<ExpenseFormDialog> {
  late final TextEditingController descriptionController;
  late final TextEditingController amountController;

  late String? selectedPaymentMethod;
  late int? selectedCategoryId;
  late DateTime selectedDate;

  @override
  void initState() {
    super.initState();

    final expense = widget.expense;
    final validCategoryIds = widget.categories.map((c) => c.id).toSet();

    descriptionController = TextEditingController(
      text: expense?.description ?? '',
    );
    amountController = TextEditingController(
      text: expense == null
          ? ''
          : expense.amount.toStringAsFixed(2).replaceAll('.', ','),
    );
    selectedPaymentMethod = PaymentMethods.all.contains(expense?.paymentMethod)
        ? expense?.paymentMethod
        : PaymentMethods.pix;
    selectedCategoryId = validCategoryIds.contains(expense?.categoryId)
        ? expense?.categoryId
        : null;
    selectedDate = expense?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    descriptionController.dispose();
    amountController.dispose();
    super.dispose();
  }

  void save() {
    final description = descriptionController.text.trim();
    final amount = parseCurrencyInput(amountController.text);

    if (description.isEmpty ||
        amount == null ||
        amount <= 0 ||
        selectedPaymentMethod == null) {
      return;
    }

    Navigator.pop(
      context,
      Expense(
        id: widget.expense?.id,
        amount: amount,
        date: selectedDate,
        description: description,
        paymentMethod: selectedPaymentMethod,
        categoryId: selectedCategoryId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(
        widget.expense == null ? 'Nova despesa' : 'Editar despesa',
        style: const TextStyle(color: AppColors.text),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: descriptionController,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(color: AppColors.text),
              decoration: const InputDecoration(labelText: 'Descrição'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(color: AppColors.text),
              decoration: const InputDecoration(labelText: 'Valor (R\$)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: selectedCategoryId,
              dropdownColor: AppColors.card,
              decoration: const InputDecoration(labelText: 'Categoria'),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Sem categoria'),
                ),
                ...widget.categories.map((category) {
                  return DropdownMenuItem<int?>(
                    value: category.id,
                    child: Text(category.name),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() {
                  selectedCategoryId = value;
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selectedPaymentMethod,
              dropdownColor: AppColors.card,
              decoration: const InputDecoration(
                labelText: 'Forma de pagamento',
              ),
              items: [
                for (final method in PaymentMethods.all)
                  DropdownMenuItem(value: method, child: Text(method)),
              ],
              onChanged: (value) {
                setState(() {
                  selectedPaymentMethod = value;
                });
              },
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );

                if (date != null) {
                  setState(() {
                    selectedDate = date;
                  });
                }
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(formatDate(selectedDate)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: save, child: const Text('Salvar')),
      ],
    );
  }
}

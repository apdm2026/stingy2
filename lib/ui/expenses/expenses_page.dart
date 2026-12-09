import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/category.dart';
import '../../data/models/expense.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/expense_repository.dart';
import 'expense_form_dialog.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  final ExpenseRepository expenseRepository = ExpenseRepository();
  final CategoryRepository categoryRepository = CategoryRepository();

  List<Expense> expenses = [];
  List<Category> categories = [];

  @override
  void initState() {
    super.initState();
    loadExpenses();
    loadCategories();
  }

  // Busca as despesas armazenadas no SQLite.
  Future<void> loadExpenses() async {
    final result = await expenseRepository.getAll();

    if (!mounted) return;

    setState(() {
      expenses = result;
    });
  }

  // Busca as categorias disponíveis no SQLite.
  Future<void> loadCategories() async {
    final result = await categoryRepository.getAll();

    if (!mounted) return;

    setState(() {
      categories = result;
    });
  }

  // Exclui uma despesa após confirmação do usuário.
  Future<void> confirmDeleteExpense(Expense expense) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          title: const Text(
            'Excluir despesa?',
            style: TextStyle(color: AppColors.text),
          ),
          content: Text(
            'Deseja realmente excluir "${expense.description ?? 'esta despesa'}"?',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    await expenseRepository.delete(expense.id!);

    await loadExpenses();
  }

  // Abre o formulário para cadastrar ou editar uma despesa.
  Future<void> showExpenseDialog({Expense? expense}) async {
    final result = await showDialog<Expense>(
      context: context,
      builder: (_) =>
          ExpenseFormDialog(expense: expense, categories: categories),
    );

    if (result == null) return;

    if (expense == null) {
      await expenseRepository.create(result);
    } else {
      await expenseRepository.update(result);
    }

    await loadExpenses();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text(
          'Despesas',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.bold),
        ),
      ),
      body: expenses.isEmpty
          ? const Center(
              child: Text(
                'Nenhuma despesa registrada.',
                style: TextStyle(color: Colors.white60),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: expenses.length,
              itemBuilder: (context, index) {
                final expense = expenses[index];

                return Card(
                  color: AppColors.card,
                  child: ListTile(
                    onTap: () => showExpenseDialog(expense: expense),
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.accent,
                      child: Icon(
                        Icons.receipt_long,
                        color: AppColors.background,
                      ),
                    ),
                    title: Text(
                      expense.description ?? 'Despesa',
                      style: const TextStyle(color: AppColors.text),
                    ),
                    subtitle: Text(
                      '${formatDate(expense.date)} • ${expense.paymentMethod ?? 'Não informado'}',
                      style: const TextStyle(color: Colors.white60),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatCurrency(expense.amount),
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          onPressed: () => confirmDeleteExpense(expense),
                          tooltip: 'Excluir despesa',
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.background,
        onPressed: showExpenseDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}

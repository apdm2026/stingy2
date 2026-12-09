import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/category.dart';

/// Formulário de categoria. Fecha devolvendo a categoria preenchida, ou nulo
/// se o usuário cancelar. Quem chama é responsável por salvar.
class CategoryFormDialog extends StatefulWidget {
  const CategoryFormDialog({super.key, this.category});

  /// Categoria em edição; nulo para cadastrar uma nova.
  final Category? category;

  @override
  State<CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<CategoryFormDialog> {
  late final TextEditingController nameController;
  late final TextEditingController budgetController;

  @override
  void initState() {
    super.initState();

    final category = widget.category;

    nameController = TextEditingController(text: category?.name ?? '');
    budgetController = TextEditingController(
      text: category == null
          ? ''
          : category.budgetLimit.toStringAsFixed(2).replaceAll('.', ','),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    budgetController.dispose();
    super.dispose();
  }

  void save() {
    final name = nameController.text.trim();

    final budget =
        double.tryParse(budgetController.text.replaceAll(',', '.')) ?? 0;

    if (name.isEmpty) return;

    final category = widget.category;

    Navigator.pop(
      context,
      Category(
        id: category?.id,
        name: name,
        color: category?.color ?? Category.defaultColor,
        icon: category?.icon ?? Category.defaultIcon,
        budgetLimit: budget,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(
        widget.category == null ? 'Nova categoria' : 'Editar categoria',
        style: const TextStyle(color: AppColors.text),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameController,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(color: AppColors.text),
            decoration: const InputDecoration(labelText: 'Nome da categoria'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: budgetController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(color: AppColors.text),
            decoration: const InputDecoration(labelText: 'Limite mensal (R\$)'),
          ),
        ],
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

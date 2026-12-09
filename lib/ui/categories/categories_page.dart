import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/category.dart';
import '../../data/repositories/category_repository.dart';
import 'category_form_dialog.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  final CategoryRepository categoryRepository = CategoryRepository();

  List<Category> categories = [];

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  // Carrega as categorias armazenadas no SQLite.
  Future<void> loadCategories() async {
    final result = await categoryRepository.getAll();

    if (!mounted) return;

    setState(() {
      categories = result;
    });
  }

  // Exclui uma categoria após confirmação do usuário.
  Future<void> confirmDeleteCategory(Category category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          title: const Text(
            'Excluir categoria?',
            style: TextStyle(color: AppColors.text),
          ),
          content: Text(
            'Deseja realmente excluir "${category.name}"?',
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

    await categoryRepository.delete(category.id!);

    await loadCategories();
  }

  // Abre o formulário para cadastrar ou editar uma categoria.
  Future<void> showCategoryDialog({Category? category}) async {
    final result = await showDialog<Category>(
      context: context,
      builder: (_) => CategoryFormDialog(category: category),
    );

    if (result == null) return;

    if (category == null) {
      await categoryRepository.create(result);
    } else {
      await categoryRepository.update(result);
    }

    await loadCategories();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text(
          'Categorias',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.bold),
        ),
      ),
      body: categories.isEmpty
          ? const Center(
              child: Text(
                'Nenhuma categoria cadastrada.',
                style: TextStyle(color: Colors.white60),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];

                return Card(
                  color: AppColors.card,
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.accent,
                      child: Icon(Icons.category, color: AppColors.background),
                    ),
                    title: GestureDetector(
                      onTap: () => showCategoryDialog(category: category),
                      child: Text(
                        category.name,
                        style: const TextStyle(color: AppColors.text),
                      ),
                    ),
                    subtitle: Text(
                      'Limite: R\$ ${category.budgetLimit}',
                      style: const TextStyle(color: Colors.white60),
                    ),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.redAccent,
                      ),
                      onPressed: () => confirmDeleteCategory(category),
                      tooltip: 'Excluir categoria',
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.background,
        onPressed: showCategoryDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}

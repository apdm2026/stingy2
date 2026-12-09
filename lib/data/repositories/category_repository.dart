import '../database/app_database.dart';
import '../models/category.dart';

class CategoryRepository {
  CategoryRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  // Cadastra uma nova categoria e devolve o ID gerado.
  Future<int> create(Category category) async {
    final db = await _database.database;

    return await db.insert('categories', category.toMap());
  }

  // Busca todas as categorias, em ordem alfabética.
  Future<List<Category>> getAll() async {
    final db = await _database.database;

    final rows = await db.query('categories', orderBy: 'name ASC');

    return rows.map(Category.fromMap).toList();
  }

  // Atualiza uma categoria já salva.
  Future<int> update(Category category) async {
    final db = await _database.database;

    return await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  // Exclui uma categoria. As despesas dela ficam sem categoria.
  Future<int> delete(int id) async {
    final db = await _database.database;

    return await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}

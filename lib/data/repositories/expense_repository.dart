import '../../core/utils/formatters.dart';
import '../database/app_database.dart';
import '../models/category_total.dart';
import '../models/expense.dart';

class ExpenseRepository {
  ExpenseRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  // Cadastra uma nova despesa e devolve o ID gerado.
  Future<int> create(Expense expense) async {
    final db = await _database.database;

    return await db.insert('expenses', expense.toMap());
  }

  // Busca todas as despesas, da mais recente para a mais antiga.
  Future<List<Expense>> getAll() async {
    final db = await _database.database;

    final rows = await db.query('expenses', orderBy: 'date DESC');

    return rows.map(Expense.fromMap).toList();
  }

  // Busca as últimas despesas com o nome de suas categorias.
  Future<List<Expense>> getRecent({int limit = 5}) async {
    final db = await _database.database;

    final rows = await db.rawQuery(
      '''
      SELECT
        expenses.*,
        categories.name AS category_name
      FROM expenses
      LEFT JOIN categories
        ON expenses.category_id = categories.id
      ORDER BY expenses.date DESC, expenses.id DESC
      LIMIT ?
      ''',
      [limit],
    );

    return rows.map(Expense.fromMap).toList();
  }

  // Agrupa as despesas do mês de [now] (padrão: hoje) por categoria.
  Future<List<CategoryTotal>> getMonthTotalsByCategory({DateTime? now}) async {
    final db = await _database.database;

    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(categories.name, 'Sem categoria') AS category_name,
        SUM(expenses.amount) AS total
      FROM expenses
      LEFT JOIN categories
        ON expenses.category_id = categories.id
      WHERE substr(expenses.date, 1, 7) = ?
      GROUP BY expenses.category_id, categories.name
      ORDER BY total DESC
      ''',
      [monthKey(now ?? DateTime.now())],
    );

    return rows.map(CategoryTotal.fromMap).toList();
  }

  // Calcula o total de despesas do mês de [now] (padrão: hoje).
  Future<double> getMonthTotal({DateTime? now}) async {
    final db = await _database.database;

    final rows = await db.rawQuery(
      '''
      SELECT SUM(amount) AS total
      FROM expenses
      WHERE substr(date, 1, 7) = ?
      ''',
      [monthKey(now ?? DateTime.now())],
    );

    return (rows.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  // Atualiza uma despesa já salva.
  Future<int> update(Expense expense) async {
    final db = await _database.database;

    return await db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  // Exclui uma despesa pelo ID.
  Future<int> delete(int id) async {
    final db = await _database.database;

    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }
}

import '../../core/utils/formatters.dart';

/// Despesa registrada pelo usuário.
class Expense {
  const Expense({
    this.id,
    required this.amount,
    required this.date,
    this.description,
    this.paymentMethod,
    this.categoryId,
    this.categoryName,
  });

  /// Nulo enquanto a despesa ainda não foi salva.
  final int? id;
  final double amount;
  final DateTime date;
  final String? description;
  final String? paymentMethod;
  final int? categoryId;

  /// Só vem preenchido nas consultas que juntam a categoria.
  final String? categoryName;

  factory Expense.fromMap(Map<String, Object?> map) {
    return Expense(
      id: map['id'] as int?,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      description: map['description'] as String?,
      paymentMethod: map['payment_method'] as String?,
      categoryId: map['category_id'] as int?,
      categoryName: map['category_name'] as String?,
    );
  }

  /// Colunas gravadas no banco. O `id` fica de fora: quem define é o SQLite.
  Map<String, Object?> toMap() {
    return {
      'amount': amount,
      'date': toIsoDate(date),
      'description': description,
      'payment_method': paymentMethod,
      'category_id': categoryId,
    };
  }
}

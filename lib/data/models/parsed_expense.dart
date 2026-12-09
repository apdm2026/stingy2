import 'category.dart';

/// Despesa sugerida a partir do que o usuário falou.
///
/// É só uma sugestão: qualquer campo pode vir vazio ou errado, então o app
/// deve mostrá-la para o usuário confirmar antes de salvar.
class ParsedExpense {
  const ParsedExpense({
    this.amount,
    this.paymentMethod,
    this.category,
    this.description = '',
    required this.date,
  });

  /// Nulo quando não foi possível achar um valor na fala.
  final double? amount;

  /// Um dos valores de `PaymentMethods`, ou nulo se não foi dito.
  final String? paymentMethod;

  /// Categoria cadastrada que combina com a fala, ou nulo.
  final Category? category;

  /// O que foi comprado ("Almoço"). Vazio se só o valor foi dito.
  final String description;

  /// Hoje, a menos que o usuário tenha dito "ontem" ou "anteontem".
  final DateTime date;
}

/// Categoria de gasto, como "Alimentação" ou "Farmácia".
class Category {
  static const String defaultColor = '#A8F16A';
  static const String defaultIcon = 'category';

  const Category({
    this.id,
    required this.name,
    this.color = defaultColor,
    this.icon = defaultIcon,
    this.budgetLimit = 0,
  });

  /// Nulo enquanto a categoria ainda não foi salva.
  final int? id;
  final String name;
  final String color;
  final String icon;
  final double budgetLimit;

  factory Category.fromMap(Map<String, Object?> map) {
    return Category(
      id: map['id'] as int?,
      name: map['name'] as String,
      color: map['color'] as String,
      icon: map['icon'] as String,
      budgetLimit: (map['budget_limit'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Colunas gravadas no banco. O `id` fica de fora: quem define é o SQLite.
  Map<String, Object?> toMap() {
    return {
      'name': name,
      'color': color,
      'icon': icon,
      'budget_limit': budgetLimit,
    };
  }
}

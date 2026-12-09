/// Total gasto em uma categoria, usado no gráfico do dashboard.
class CategoryTotal {
  const CategoryTotal({required this.categoryName, required this.total});

  final String categoryName;
  final double total;

  factory CategoryTotal.fromMap(Map<String, Object?> map) {
    return CategoryTotal(
      categoryName: map['category_name'] as String,
      total: (map['total'] as num).toDouble(),
    );
  }
}

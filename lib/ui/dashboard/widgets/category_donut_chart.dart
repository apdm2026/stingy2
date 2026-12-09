import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/category_total.dart';

class CategoryDonutChart extends StatelessWidget {
  final List<CategoryTotal> data;

  const CategoryDonutChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(
        child: Text(
          'Sem despesas neste mês',
          style: TextStyle(color: Colors.white60),
        ),
      );
    }

    final sections = data.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;

      return PieChartSectionData(
        value: item.total,
        color: AppColors.chart[index % AppColors.chart.length],
        radius: 24,
        showTitle: false,
      );
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 190,
          child: PieChart(
            PieChartData(
              sections: sections,
              centerSpaceRadius: 58,
              sectionsSpace: 3,
            ),
          ),
        ),
        const SizedBox(height: 16),
        ...data.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final total = item.total;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: AppColors.chart[index % AppColors.chart.length],
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.categoryName,
                    style: const TextStyle(color: AppColors.text, fontSize: 13),
                  ),
                ),
                Text(
                  formatCurrency(total),
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

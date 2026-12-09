import 'package:material_ui/material_ui.dart';

/// Cores do visual do Stingy, definidas em um único lugar.
class AppColors {
  const AppColors._();

  static const Color background = Color(0xFF1B1C23);
  static const Color card = Color(0xFF252630);
  static const Color accent = Color(0xFFA8F16A);
  static const Color text = Color(0xFFF2F2F4);

  /// Paleta do gráfico de rosca por categoria.
  static const List<Color> chart = [
    Color(0xFFA8F16A),
    Color(0xFF65B8A6),
    Color(0xFF8B9EFF),
    Color(0xFFFFC36A),
    Color(0xFFE58AAE),
    Color(0xFFB69CFF),
  ];
}

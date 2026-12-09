/// Formata um valor em reais no padrão brasileiro: `R$ 45,00`.
String formatCurrency(double value) {
  return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
}

/// Data no formato `aaaa-mm-dd`, o mesmo usado para guardar no banco.
String toIsoDate(DateTime date) {
  return '${date.year}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

/// Mês no formato `aaaa-mm`, usado para filtrar as despesas do mês.
String monthKey(DateTime date) => toIsoDate(date).substring(0, 7);

/// Data no formato brasileiro: `29/11/2026`.
String formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

/// Lê um valor digitado pelo usuário: `45`, `45,5`, `R$ 1.500,50`.
/// Devolve nulo se não for um número.
double? parseCurrencyInput(String input) {
  var text = input.replaceAll(RegExp(r'[Rr]\$|\s'), '');

  // Com vírgula, o ponto é separador de milhar: "1.500,50".
  if (text.contains(',')) {
    text = text.replaceAll('.', '').replaceAll(',', '.');
  }

  return double.tryParse(text);
}

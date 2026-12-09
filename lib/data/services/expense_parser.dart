import '../models/category.dart';
import '../models/parsed_expense.dart';
import '../models/payment_method.dart';

/// Transforma o texto falado em uma despesa sugerida, por exemplo:
/// "Gastei 45 reais no almoço com cartão de crédito" vira valor 45,
/// descrição "Almoço" e pagamento "Cartão de crédito".
///
/// Roda só com regras sobre o texto, sem rede. Entende valores em dígitos
/// ("45", "45,90", "R$ 1.500", "2 mil") e por extenso ("quarenta e cinco
/// reais", "mil e quinhentos", "cinquenta centavos"), além de "ontem" e
/// "anteontem".
class ExpenseParser {
  const ExpenseParser();

  ParsedExpense parse(
    String text, {
    List<Category> categories = const [],
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final tokens = _tokenize(text);
    final norm = [for (final token in tokens) token.norm];
    final used = List<bool>.filled(tokens.length, false);

    void markUsed(int start, int end) {
      for (var i = start; i < end; i++) {
        used[i] = true;
      }
    }

    final money = _pickMoney(_findMoney(norm));
    if (money != null) markUsed(money.start, money.end);

    final payment = _findPayment(norm, used);
    String? paymentMethod;
    if (payment != null) {
      paymentMethod = payment.method;
      markUsed(payment.start, payment.end);
    }

    var daysAgo = 0;
    for (var i = 0; i < norm.length; i++) {
      final days = _relativeDays[norm[i]];
      if (days == null) continue;
      daysAgo = days;
      used[i] = true;
    }

    return ParsedExpense(
      amount: money?.value,
      paymentMethod: paymentMethod,
      category: _matchCategory(categories, norm, used),
      description: _buildDescription(tokens, used),
      date: DateTime(today.year, today.month, today.day - daysAgo),
    );
  }

  // ---------------------------------------------------------------- tokens

  static List<_Token> _tokenize(String text) {
    // Separa o símbolo de moeda do número: "R$45" vira "R$ 45".
    final spaced = text.replaceAllMapped(RegExp(r'\b[rR]\$\s*'), (_) => 'R\$ ');

    return [
      for (final word in spaced.split(RegExp(r'\s+')))
        if (_normalize(word).isNotEmpty) _Token(word, _normalize(word)),
    ];
  }

  /// Minúsculas, sem acento e sem pontuação nas pontas ("café," vira "cafe").
  static String _normalize(String word) {
    final buffer = StringBuffer();

    for (final rune in word.toLowerCase().runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_accents[char] ?? char);
    }

    return buffer.toString().replaceAll(
      RegExp(r'^[^a-z0-9$]+|[^a-z0-9$]+$'),
      '',
    );
  }

  // ----------------------------------------------------------------- valor

  /// Acha todas as expressões de dinheiro do texto.
  static List<_Money> _findMoney(List<String> norm) {
    final found = <_Money>[];
    var i = 0;

    while (i < norm.length) {
      final hasSymbol = norm[i] == 'r\$';
      final numberStart = hasSymbol ? i + 1 : i;

      final number = numberStart < norm.length
          ? _readNumber(norm, numberStart)
          : null;

      if (number == null) {
        i++;
        continue;
      }

      var value = number.value;
      var end = number.end;
      var strong = hasSymbol;

      if (end < norm.length && _currencyWords.contains(norm[end])) {
        strong = true;
        end++;

        final cents = _readCents(norm, end);
        if (cents != null) {
          value += cents.value / 100;
          end = cents.end;
        }
      } else if (end < norm.length && norm[end] == 'centavos') {
        strong = true;
        value /= 100;
        end++;
      } else if (number.fromWords && !hasSymbol) {
        // Número por extenso só vale quando vem com "reais" ou "centavos",
        // senão "um almoço" viraria o valor 1.
        i++;
        continue;
      }

      found.add(
        _Money(
          start: i,
          end: end,
          value: value,
          strong: strong,
          afterTrigger: i > 0 && _valueTriggers.contains(norm[i - 1]),
        ),
      );
      i = end;
    }

    return found;
  }

  /// Escolhe a expressão que é o valor da despesa: a que tem "reais" ou "R$";
  /// senão a que vem depois de "gastei", "paguei", "por"...; senão a primeira.
  static _Money? _pickMoney(List<_Money> candidates) {
    final valid = candidates.where((money) => money.value > 0).toList();

    for (final money in valid) {
      if (money.strong) return money;
    }
    for (final money in valid) {
      if (money.afterTrigger) return money;
    }

    return valid.isEmpty ? null : valid.first;
  }

  /// Lê um número a partir de [start], em dígitos ou por extenso.
  static _Number? _readNumber(List<String> norm, int start) {
    final digits = _parseDigits(norm[start]);

    if (digits != null) {
      var end = start + 1;
      var value = digits;

      if (end < norm.length && norm[end] == 'mil') {
        value *= 1000;
        end++;

        // "2 mil e 500": soma o resto, senão o valor sairia como só 500.
        final rest = end + 1 < norm.length && norm[end] == 'e'
            ? int.tryParse(norm[end + 1])
            : null;
        if (rest != null && norm[end + 1].length <= 3) {
          value += rest;
          end += 2;
        }
      }

      return _Number(value, end, fromWords: false);
    }

    final words = _readNumberWords(norm, start);
    if (words == null) return null;

    return _Number(words.value.toDouble(), words.end, fromWords: true);
  }

  static final _thousandsFormat = RegExp(r'^\d{1,3}(\.\d{3})+(,\d{1,2})?$');
  static final _decimalFormat = RegExp(r'^\d+([.,]\d{1,2})?$');

  /// "45", "45,90", "45.90" ou "1.500,00". Ponto com 3 casas é milhar.
  static double? _parseDigits(String token) {
    if (_thousandsFormat.hasMatch(token)) {
      return double.parse(token.replaceAll('.', '').replaceAll(',', '.'));
    }
    if (_decimalFormat.hasMatch(token)) {
      return double.parse(token.replaceAll(',', '.'));
    }
    return null;
  }

  /// Centavos depois de "reais": "e 50", "e 50 centavos", "e cinquenta".
  static _Cents? _readCents(List<String> norm, int start) {
    if (start + 1 >= norm.length || norm[start] != 'e') return null;

    final token = norm[start + 1];
    int? value;
    var end = start + 2;

    final digits = int.tryParse(token);
    if (digits != null && token.length <= 2) {
      value = digits;
    } else {
      final words = _readNumberWords(norm, start + 1);
      if (words != null && words.value < 100) {
        value = words.value;
        end = words.end;
      }
    }

    if (value == null) return null;
    if (end < norm.length && norm[end] == 'centavos') end++;

    return _Cents(value, end);
  }

  /// Converte uma sequência de palavras de número ("cento e vinte e cinco",
  /// "mil e quinhentos") em inteiro. Devolve nulo se [start] não for número.
  static _Words? _readNumberWords(List<String> norm, int start) {
    var total = 0;
    var current = 0;
    var i = start;

    bool isNumberWord(int index) => _numberWords.containsKey(norm[index]);

    while (i < norm.length) {
      if (isNumberWord(i)) {
        final value = _numberWords[norm[i]]!;

        if (value == 1000) {
          total += (current == 0 ? 1 : current) * 1000;
          current = 0;
        } else {
          current += value;
        }
        i++;
      } else if (norm[i] == 'e' && i > start && i + 1 < norm.length) {
        if (!isNumberWord(i + 1)) break;
        i++;
      } else {
        break;
      }
    }

    if (i == start) return null;

    return _Words(total + current, i);
  }

  // ------------------------------------------------------------- pagamento

  static _Payment? _findPayment(List<String> norm, List<bool> used) {
    for (var i = 0; i < norm.length; i++) {
      for (final pattern in _paymentPatterns) {
        final words = pattern.words;
        if (i + words.length > norm.length) continue;

        var matches = true;
        for (var j = 0; j < words.length; j++) {
          if (used[i + j] || norm[i + j] != words[j]) {
            matches = false;
            break;
          }
        }

        if (matches) {
          return _Payment(pattern.method, i, i + words.length);
        }
      }
    }

    return null;
  }

  // ------------------------------------------------------------- categoria

  /// Procura primeiro o nome da categoria na fala ("ifood", "farmácia") e,
  /// se não achar, palavras típicas do assunto ("almoço" → Alimentação).
  static Category? _matchCategory(
    List<Category> categories,
    List<String> norm,
    List<bool> used,
  ) {
    if (categories.isEmpty) return null;

    final spoken = [
      for (var i = 0; i < norm.length; i++)
        if (!used[i]) _stem(norm[i]),
    ];

    Category? byName;
    var bestLength = 0;

    for (final category in categories) {
      final nameWords = [
        for (final word in category.name.split(RegExp(r'\s+')))
          if (_normalize(word).isNotEmpty) _stem(_normalize(word)),
      ];

      if (nameWords.length > bestLength &&
          _containsSequence(spoken, nameWords)) {
        byName = category;
        bestLength = nameWords.length;
      }
    }

    if (byName != null) return byName;

    for (final group in _subjectGroups) {
      if (!spoken.any(group.words.contains)) continue;

      for (final category in categories) {
        final name = _normalize(category.name);
        if (group.categoryStems.any(name.contains)) return category;
      }
    }

    return null;
  }

  static bool _containsSequence(List<String> haystack, List<String> needle) {
    if (needle.isEmpty || needle.length > haystack.length) return false;

    for (var i = 0; i <= haystack.length - needle.length; i++) {
      var matches = true;
      for (var j = 0; j < needle.length; j++) {
        if (haystack[i + j] != needle[j]) {
          matches = false;
          break;
        }
      }
      if (matches) return true;
    }

    return false;
  }

  /// Tira o "s" final para "lanches" casar com "lanche".
  static String _stem(String word) {
    return word.length > 3 && word.endsWith('s')
        ? word.substring(0, word.length - 1)
        : word;
  }

  // ------------------------------------------------------------- descrição

  /// Sobra da fala sem valor, pagamento e data, sem verbos e preposições nas
  /// pontas: "Gastei no almoço com" vira "Almoço".
  static String _buildDescription(List<_Token> tokens, List<bool> used) {
    final rest = [
      for (var i = 0; i < tokens.length; i++)
        if (!used[i]) tokens[i],
    ];

    var start = 0;
    var end = rest.length;

    while (start < end && _fillerWords.contains(rest[start].norm)) {
      start++;
    }
    while (end > start && _fillerWords.contains(rest[end - 1].norm)) {
      end--;
    }

    final text = rest
        .sublist(start, end)
        .map(
          (token) => token.raw.replaceAll(
            RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true),
            '',
          ),
        )
        .join(' ');

    if (text.isEmpty) return '';

    return text[0].toUpperCase() + text.substring(1);
  }
}

class _Token {
  const _Token(this.raw, this.norm);

  /// Como foi falado, com acento.
  final String raw;

  /// Minúsculo e sem acento, para comparar.
  final String norm;
}

class _Number {
  const _Number(this.value, this.end, {required this.fromWords});

  final double value;
  final int end;
  final bool fromWords;
}

class _Words {
  const _Words(this.value, this.end);

  final int value;
  final int end;
}

class _Cents {
  const _Cents(this.value, this.end);

  final int value;
  final int end;
}

class _Money {
  const _Money({
    required this.start,
    required this.end,
    required this.value,
    required this.strong,
    required this.afterTrigger,
  });

  final int start;
  final int end;
  final double value;

  /// Veio com "R$", "reais" ou "centavos".
  final bool strong;

  /// Veio logo depois de "gastei", "paguei", "por"...
  final bool afterTrigger;
}

class _Payment {
  const _Payment(this.method, this.start, this.end);

  final String method;
  final int start;
  final int end;
}

class _PaymentPattern {
  const _PaymentPattern(this.words, this.method);

  final List<String> words;
  final String method;
}

class _SubjectGroup {
  const _SubjectGroup({required this.categoryStems, required this.words});

  /// Trechos do nome de uma categoria que pertence a este assunto.
  final List<String> categoryStems;

  /// Palavras da fala (já sem acento e sem "s" final) deste assunto.
  final Set<String> words;
}

const Map<String, String> _accents = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
};

const Set<String> _currencyWords = {'reais', 'real', 'conto', 'contos'};

/// Palavras que costumam vir logo antes do valor.
const Set<String> _valueTriggers = {
  'gastei',
  'paguei',
  'gasto',
  'custou',
  'custa',
  'foi',
  'deu',
  'por',
  'total',
  'valor',
};

const Map<String, int> _relativeDays = {'hoje': 0, 'ontem': 1, 'anteontem': 2};

const Map<String, int> _numberWords = {
  'zero': 0,
  'um': 1,
  'uma': 1,
  'dois': 2,
  'duas': 2,
  'tres': 3,
  'quatro': 4,
  'cinco': 5,
  'seis': 6,
  'sete': 7,
  'oito': 8,
  'nove': 9,
  'dez': 10,
  'onze': 11,
  'doze': 12,
  'treze': 13,
  'catorze': 14,
  'quatorze': 14,
  'quinze': 15,
  'dezesseis': 16,
  'dezessete': 17,
  'dezoito': 18,
  'dezenove': 19,
  'vinte': 20,
  'trinta': 30,
  'quarenta': 40,
  'cinquenta': 50,
  'sessenta': 60,
  'setenta': 70,
  'oitenta': 80,
  'noventa': 90,
  'cem': 100,
  'cento': 100,
  'duzentos': 200,
  'trezentos': 300,
  'quatrocentos': 400,
  'quinhentos': 500,
  'seiscentos': 600,
  'setecentos': 700,
  'oitocentos': 800,
  'novecentos': 900,
  'mil': 1000,
};

/// Em ordem de prioridade: as expressões mais longas primeiro.
const List<_PaymentPattern> _paymentPatterns = [
  _PaymentPattern(['cartao', 'de', 'credito'], PaymentMethods.credit),
  _PaymentPattern(['cartao', 'de', 'debito'], PaymentMethods.debit),
  _PaymentPattern(['cartao', 'credito'], PaymentMethods.credit),
  _PaymentPattern(['cartao', 'debito'], PaymentMethods.debit),
  _PaymentPattern(['credito'], PaymentMethods.credit),
  _PaymentPattern(['debito'], PaymentMethods.debit),
  _PaymentPattern(['pix'], PaymentMethods.pix),
  _PaymentPattern(['dinheiro'], PaymentMethods.cash),
  _PaymentPattern(['especie'], PaymentMethods.cash),
  // "No cartão" sem dizer qual: assume crédito, que o usuário confirma depois.
  _PaymentPattern(['cartao'], PaymentMethods.credit),
];

const List<_SubjectGroup> _subjectGroups = [
  _SubjectGroup(
    categoryStems: ['aliment', 'comida', 'restaurante', 'mercado', 'refeic'],
    words: {
      'almoco',
      'jantar',
      'janta',
      'cafe',
      'lanche',
      'pizza',
      'hamburguer',
      'padaria',
      'restaurante',
      'mercado',
      'supermercado',
      'feira',
      'acai',
      'sorvete',
      'ifood',
      'comida',
      'bebida',
      'churrasco',
      'sushi',
      'marmita',
    },
  ),
  _SubjectGroup(
    categoryStems: ['transport', 'locomoc', 'mobilid', 'veicul'],
    words: {
      'uber',
      'taxi',
      'onibu',
      'metro',
      'gasolina',
      'combustivel',
      'etanol',
      'estacionamento',
      'pedagio',
      'passagem',
      'bilhete',
      'corrida',
    },
  ),
  _SubjectGroup(
    categoryStems: ['saude', 'farmac', 'medic', 'remedio'],
    words: {
      'farmacia',
      'remedio',
      'medico',
      'consulta',
      'dentista',
      'exame',
      'hospital',
      'vacina',
      'terapia',
      'psicologo',
    },
  ),
  _SubjectGroup(
    categoryStems: ['lazer', 'entreten', 'divers'],
    words: {
      'cinema',
      'show',
      'balada',
      'festa',
      'jogo',
      'netflix',
      'spotify',
      'streaming',
      'viagem',
      'teatro',
      'ingresso',
      'passeio',
      'parque',
    },
  ),
  _SubjectGroup(
    categoryStems: ['moradia', 'casa', 'conta', 'habitac'],
    words: {
      'aluguel',
      'condominio',
      'luz',
      'agua',
      'internet',
      'gas',
      'energia',
      'iptu',
      'telefone',
    },
  ),
  _SubjectGroup(
    categoryStems: ['educ', 'estudo', 'curso', 'escola'],
    words: {
      'curso',
      'livro',
      'faculdade',
      'escola',
      'mensalidade',
      'apostila',
      'aula',
    },
  ),
];

/// Verbos, artigos e preposições que sobram nas pontas da descrição.
const Set<String> _fillerWords = {
  'gastei',
  'gastamos',
  'paguei',
  'pagamos',
  'comprei',
  'compramos',
  'gasto',
  'despesa',
  'foi',
  'foram',
  'deu',
  'custou',
  'de',
  'do',
  'da',
  'dos',
  'das',
  'no',
  'na',
  'nos',
  'nas',
  'em',
  'com',
  'por',
  'pra',
  'para',
  'pelo',
  'pela',
  'o',
  'a',
  'os',
  'as',
  'um',
  'uma',
  'usando',
  'via',
  'e',
  'que',
  'ao',
  'aos',
};

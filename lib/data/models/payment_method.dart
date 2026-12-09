/// Formas de pagamento aceitas pelo app. O banco guarda o texto como está.
class PaymentMethods {
  const PaymentMethods._();

  static const String pix = 'Pix';
  static const String cash = 'Dinheiro';
  static const String credit = 'Cartão de crédito';
  static const String debit = 'Cartão de débito';

  static const List<String> all = [pix, cash, credit, debit];
}

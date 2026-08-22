import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nil_lav_caixa/main.dart';

void main() {
  test('semana inicia na segunda-feira', () {
    expect(dateSql(monday(DateTime(2026, 8, 22))), '2026-08-17');
  });

  test('valor em real usa centavos', () {
    expect(money(Decimal.parse('222.70')), contains('222,70'));
  });
}

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nil_lav_caixa/main.dart';
import 'package:nil_lav_caixa/update/version.dart';

class FakeCashApi extends CashApi {
  FakeCashApi() : super();

  Totals totals = Totals(Decimal.parse('100.00'), Decimal.parse('25.00'));
  List<Move> movements = [
    Move('test', DateTime(2026, 8, 22), 'entrada', 'boleto', 'Teste visual', Decimal.parse('1.23'), null),
  ];

  @override
  Future<List<Move>> list(DateTime start, DateTime end, {int limit = 50}) async => movements;

  @override
  Future<Totals> total(DateTime start, DateTime end) async => totals;

  void simulateConfirmedMutation() {
    totals = Totals(Decimal.parse('100.00'), Decimal.parse('225.00'));
    movements = [Move('new', DateTime(2026, 8, 22), 'saida', 'despesas', 'teste saida atualizado', Decimal.parse('200.00'), null), ...movements];
    notifyListeners();
  }
}

void main() {
  test('semana inicia na segunda-feira', () {
    expect(dateSql(monday(DateTime(2026, 8, 22))), '2026-08-17');
  });

  test('valor em real usa centavos', () {
    expect(money(Decimal.parse('222.70')), contains('222,70'));
  });

  test('comparação de versões respeita SemVer', () {
    expect(AppVersion.parse('1.1.0').compareTo(AppVersion.parse('1.0.9')), greaterThan(0));
    expect(AppVersion.parse('1.0.1-test').compareTo(AppVersion.parse('1.0.0')), greaterThan(0));
    expect(AppVersion.parse('1.0.1-test').compareTo(AppVersion.parse('1.0.1')), lessThan(0));
  });

  testWidgets('Resumo renderiza conteúdo após autenticação', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Summary(api: FakeCashApi(), onNewMove: () {}))));
    await tester.pumpAndSettle();
    expect(find.text('Resumo do caixa'), findsOneWidget);
    expect(find.text('Saldo acumulado'), findsOneWidget);
    expect(find.text('Semana atual'), findsOneWidget);
    expect(find.text('Últimas movimentações'), findsOneWidget);
  });

  testWidgets('Novo lançamento renderiza formulário completo', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: NewMove(api: FakeCashApi()))));
    expect(find.text('Novo lançamento'), findsOneWidget);
    expect(find.text('Entrada'), findsOneWidget);
    expect(find.text('Saída'), findsOneWidget);
    expect(find.text('Descrição'), findsOneWidget);
    expect(find.text(r'Valor (R$)'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Boleto'), findsOneWidget);
    expect(find.text('SALVAR'), findsOneWidget);
  });

  testWidgets('Histórico renderiza filtros e conteúdo', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: History(api: FakeCashApi()))));
    await tester.pumpAndSettle();
    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('Esta semana'), findsOneWidget);
    expect(find.text('Este mês'), findsOneWidget);
    expect(find.text('Este ano'), findsOneWidget);
    expect(find.text('Data inicial'), findsOneWidget);
    expect(find.text('Data final'), findsOneWidget);
    expect(find.text('Aplicar período'), findsOneWidget);
  });

  testWidgets('mutação confirmada atualiza Resumo e Histórico mantidos no IndexedStack', (tester) async {
    final api = FakeCashApi();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: IndexedStack(index: 0, children: [Summary(api: api, onNewMove: () {}), History(api: api)]))));
    await tester.pumpAndSettle();

    api.simulateConfirmedMutation();
    await tester.pumpAndSettle();

    expect(find.text('teste saida atualizado', skipOffstage: false), findsNWidgets(2));
    expect(find.textContaining('125,00', skipOffstage: false), findsWidgets);
  });
}

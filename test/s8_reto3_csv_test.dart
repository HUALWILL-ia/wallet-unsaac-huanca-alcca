import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/category_csv.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

Movement _m(String id, String category, double amount) => Movement(
  id: id,
  title: 'Título privado $id',
  category: category,
  amount: amount,
  type: MovementType.expense,
  date: DateTime(2026, 11, 6),
);

DashboardData _data(List<Movement> movements) =>
    DashboardCalculator.build(WalletSummary(movements: movements));

void main() {
  group('Reto 3 — CategoryCsv', () {
    test('encabezado, filas de mayor a menor y fila de total', () {
      final csv = CategoryCsv.build(
        _data([
          _m('a', 'Transporte', 48),
          _m('b', 'Educación', 1200),
          _m('c', 'Transporte', 12.5),
        ]),
      );

      expect(
        csv,
        'categoria,movimientos,total\r\n'
        'Educación,1,1200.00\r\n'
        'Transporte,2,60.50\r\n'
        'TOTAL,3,1260.50\r\n',
      );
    });

    test('escapa comas y comillas según RFC 4180', () {
      expect(CategoryCsv.escape('Comida, bebida'), '"Comida, bebida"');
      expect(CategoryCsv.escape('El "menú"'), '"El ""menú"""');
      expect(CategoryCsv.escape('Línea\nnueva'), '"Línea\nnueva"');
      expect(CategoryCsv.escape('Servicios'), 'Servicios');
    });

    test('neutraliza la inyección de fórmulas', () {
      expect(CategoryCsv.escape('=HYPERLINK("x")'), '"\'=HYPERLINK(""x"")"');
      expect(CategoryCsv.escape('+51 999'), "'+51 999");
      expect(CategoryCsv.escape('-10'), "'-10");
      expect(CategoryCsv.escape('@SUM(A1)'), "'@SUM(A1)");
    });

    test('no exporta títulos, identificadores ni fechas', () {
      final csv = CategoryCsv.build(_data([_m('tx-001', 'Servicios', 89.9)]));

      expect(csv, isNot(contains('Título privado')));
      expect(csv, isNot(contains('tx-001')));
      expect(csv, isNot(contains('2026')));
    });

    test('sin datos solo queda el encabezado', () {
      expect(CategoryCsv.build(_data(const [])), 'categoria,movimientos,total\r\n');
    });
  });

  group('Reto 3 — botón del panel', () {
    testWidgets('copia el CSV al portapapeles y avisa', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<MovementsBloc>(
            create: (_) => MovementsBloc(
              repository: InMemoryWalletRepository(latency: Duration.zero),
            )..add(const MovementsStarted()),
            child: const DashboardPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dashboard_export_csv')));
      await tester.pumpAndSettle();

      expect(copied, startsWith('categoria,movimientos,total\r\n'));
      expect(copied, contains('Trabajo,1,1200.00'));
      expect(
        find.text('Resumen copiado como CSV (7 categorías).'),
        findsOneWidget,
      );
    });
  });
}

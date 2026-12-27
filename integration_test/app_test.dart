import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

/// Sesión 9: flujo crítico en un dispositivo o emulador real.
///
/// Arranca la app completa (router, guardián, blocs y pantallas reales) en
/// su modo local: cuenta de demostración y movimientos en memoria. Así la
/// prueba no depende de la red, no escribe en el Firestore de producción y
/// siempre parte de los mismos 7 movimientos.
///
/// Ejecutar: flutter test integration_test/app_test.dart -d emulator-5554
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('acceso → billetera → panel con sus dos gráficas', (
    tester,
  ) async {
    // 1. Abrir la app.
    await tester.pumpWidget(
      WalletApp(
        firebaseStatus: const FirebaseStatus.notConfigured(),
        authRepository: InMemoryAuthRepository(),
        walletRepository: InMemoryWalletRepository(),
      ),
    );
    await tester.pumpAndSettle();

    // 2. Iniciar sesión con la cuenta de demostración.
    expect(find.byKey(const Key('login_submit')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('login_email')),
      'estudiante@unsaac.edu.pe',
    );
    await tester.enterText(find.byKey(const Key('login_password')), 'wallet123');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 3. Ver la billetera con el saldo de demostración.
    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.text('S/ 1,274.60'), findsOneWidget);

    // 4. Abrir la pestaña Panel.
    await tester.tap(find.text('Panel'));
    await tester.pumpAndSettle();
    expect(find.text('Resumen financiero'), findsOneWidget);

    // 5. Verificar las dos gráficas.
    expect(find.text('Distribución por categoría'), findsOneWidget);
    expect(find.byType(PieChart), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(BarChart),
      300,
      scrollable: find
          .descendant(
            of: find.byType(DashboardPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Ingresos y egresos por mes'), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
  });
}

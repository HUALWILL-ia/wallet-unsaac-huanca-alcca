import 'dart:async';

import 'package:flutter/foundation.dart';

/// Adapta un stream al contrato [Listenable] que espera `GoRouter`.
///
/// `refreshListenable` vuelve a evaluar el `redirect` cada vez que el bloc de
/// autenticación emite. Así, iniciar o cerrar sesión navega sin que la
/// pantalla tenga que llamar a `context.go`.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  /// Sin esta cancelación, el listener quedaría vivo tras cerrar la app.
  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'business_clock.dart';

/// Día de negocio en La Paz que avanza solo: a medianoche de Bolivia y al
/// reanudar la app ([BusinessDayController.check]). Los periodos de consulta
/// lo observan para no quedarse en el día anterior.
class BusinessDayController extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.onDispose(() => _timer?.cancel());
    _schedule();
    return BusinessClock.today();
  }

  /// Revisa si cambió el día (p. ej. al volver del segundo plano).
  void check() {
    final today = BusinessClock.today();
    if (today != state) state = today;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final now = BusinessClock.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    // Un segundo de margen para caer ya en el día nuevo.
    _timer = Timer(
      midnight.difference(now) + const Duration(seconds: 1),
      check,
    );
  }
}

final businessDayProvider = NotifierProvider<BusinessDayController, DateTime>(
  BusinessDayController.new,
);

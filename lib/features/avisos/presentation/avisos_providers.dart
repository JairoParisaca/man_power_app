import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../core/network/network_providers.dart';
import '../../../shared/domain/avisos/aviso.dart';

/// Una fuente de avisos: cualquier provider que entregue `List<Aviso>`.
typedef FuenteAvisos = ProviderListenable<List<Aviso>>;

/// Resuelve la acción de un aviso (abrir una hoja, navegar…).
typedef EjecutarAccionAviso = void Function(
  BuildContext context,
  AccionAviso accion,
);

/// Fuentes registradas. La bandeja no conoce las funciones: `app/avisos` las
/// inyecta al arrancar (ver `avisosOverrides`).
final fuentesDeAvisosProvider = Provider<List<FuenteAvisos>>((ref) => const []);

/// Acción de un aviso, inyectada por `app/avisos`.
final ejecutarAccionAvisoProvider = Provider<EjecutarAccionAviso>(
  (ref) => (_, _) {},
);

/// Lo que el usuario ya hizo con un aviso. Son valores independientes.
@immutable
class EstadoAviso {
  const EstadoAviso({
    this.hablado = false,
    this.leido = false,
    this.descartado = false,
  });

  /// La mascota ya lo dijo en una nube.
  final bool hablado;
  final bool leido;
  final bool descartado;

  EstadoAviso copyWith({bool? hablado, bool? leido, bool? descartado}) =>
      EstadoAviso(
        hablado: hablado ?? this.hablado,
        leido: leido ?? this.leido,
        descartado: descartado ?? this.descartado,
      );
}

/// Estado de cada aviso por id. Se reinicia al cambiar de sesión, así una
/// cuenta nunca hereda los avisos de otra.
// Prototipo (Fase 0): en memoria. La Fase 1 lo guarda por cuenta.
class EstadosAvisosController extends Notifier<Map<String, EstadoAviso>> {
  @override
  Map<String, EstadoAviso> build() {
    ref.watch(sesionIdProvider);
    return const {};
  }

  EstadoAviso de(String id) => state[id] ?? const EstadoAviso();

  void _poner(String id, EstadoAviso Function(EstadoAviso) cambio) =>
      state = {...state, id: cambio(de(id))};

  void marcarHablado(String id) => _poner(id, (e) => e.copyWith(hablado: true));

  void marcarLeido(String id) => _poner(id, (e) => e.copyWith(leido: true));

  void descartar(String id) =>
      _poner(id, (e) => e.copyWith(descartado: true, leido: true));
}

final estadosAvisosProvider =
    NotifierProvider<EstadosAvisosController, Map<String, EstadoAviso>>(
      EstadosAvisosController.new,
    );

/// Avisos vigentes y no descartados, sin duplicados y en orden de prioridad.
final avisosProvider = Provider.autoDispose<List<Aviso>>((ref) {
  final estados = ref.watch(estadosAvisosProvider);
  final ahora = DateTime.now();
  final porId = <String, Aviso>{};
  for (final fuente in ref.watch(fuentesDeAvisosProvider)) {
    for (final aviso in ref.watch(fuente)) {
      final vencido = aviso.vence != null && !aviso.vence!.isAfter(ahora);
      if (vencido || (estados[aviso.id]?.descartado ?? false)) continue;
      porId.putIfAbsent(aviso.id, () => aviso);
    }
  }
  return porId.values.toList()..sort(compararAvisos);
});

/// Avisos vigentes sin leer: el contador de la mascota.
final avisosNoLeidosProvider = Provider.autoDispose<int>((ref) {
  final estados = ref.watch(estadosAvisosProvider);
  return ref
      .watch(avisosProvider)
      .where((a) => !(estados[a.id]?.leido ?? false))
      .length;
});

/// El aviso que la mascota está diciendo ahora (o `null`).
///
/// Habla una vez por visita y una vez por evento. Una visita empieza al abrir
/// la app o al volver tras [pausaNuevaVisita] en segundo plano.
class NubeController extends Notifier<Aviso?> {
  static const pausaNuevaVisita = Duration(minutes: 15);

  bool _hablo = false;

  @override
  Aviso? build() {
    ref.watch(sesionIdProvider);
    _hablo = false;
    return null;
  }

  /// El aviso que hablaría ahora, si puede hablar en esta visita.
  Aviso? candidato() {
    if (_hablo) return null;
    final estados = ref.read(estadosAvisosProvider);
    for (final a in ref.read(avisosProvider)) {
      final e = estados[a.id] ?? const EstadoAviso();
      if (a.puedeHablar && !e.hablado && !e.leido) return a;
    }
    return null;
  }

  void hablar(Aviso aviso) {
    if (_hablo) return;
    _hablo = true;
    ref.read(estadosAvisosProvider.notifier).marcarHablado(aviso.id);
    state = aviso;
  }

  void callar() => state = null;

  void nuevaVisita() => _hablo = false;
}

final nubeProvider = NotifierProvider<NubeController, Aviso?>(
  NubeController.new,
);

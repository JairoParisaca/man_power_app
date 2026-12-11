import 'package:flutter_riverpod/misc.dart';

import '../../features/avisos/presentation/avisos_providers.dart';
import 'avisos_demo.dart';
import 'ejecutar_accion_aviso.dart';

/// Fuentes de avisos de la app. Agregar una función que avisa algo es
/// agregar su provider aquí (una línea).
List<FuenteAvisos> get fuentesDeAvisos => [
  if (avisosDemoActivos) avisosDemoProvider,
];

/// Conecta la bandeja con las funciones de la app (ver `appOverrides`).
List<Override> avisosOverrides() => [
  fuentesDeAvisosProvider.overrideWithValue(fuentesDeAvisos),
  ejecutarAccionAvisoProvider.overrideWithValue(ejecutarAccionAviso),
];

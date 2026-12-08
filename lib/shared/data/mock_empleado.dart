import 'package:flutter/material.dart';

import '../domain/empleado.dart';

/// Empleado de prueba usado por los repositorios mock.
const empleadoMock = Empleado(
  codigo: '1042',
  usuario: 'mgarcia.kais',
  nombre: 'Mariana',
  apellido: 'García',
  area: 'Contabilidad',
  sede: 'Oficina Central',
  correo: 'mgarcia@kais.com',
  jornada: Jornada(
    entrada: TimeOfDay(hour: 7, minute: 30),
    salida: TimeOfDay(hour: 16, minute: 30),
    inicioAlmuerzo: TimeOfDay(hour: 12, minute: 0),
    finAlmuerzo: TimeOfDay(hour: 13, minute: 0),
  ),
);

/// Latencia simulada de red para los mocks.
const mockLatency = Duration(milliseconds: 450);

import 'package:flutter/foundation.dart';

import '../../../core/utils/json_reader.dart';

/// Rol con el que se agrupan permisos (`roles[]`).
@immutable
class RolUsuario {
  const RolUsuario({required this.id, required this.nombre});

  factory RolUsuario.fromJson(Map<String, dynamic> j) =>
      RolUsuario(id: j.integer('id'), nombre: j.str('nombre'));

  final int id;
  final String nombre;
}

/// Permisos personales de vacaciones (`vacaciones.personales.*`).
enum PermisoVacaciones {
  ver('vacaciones.personales.ver'),
  crear('vacaciones.personales.crear'),
  editar('vacaciones.personales.editar'),
  anular('vacaciones.personales.anular'),
  programar('vacaciones.personales.programar');

  const PermisoVacaciones(this.clave);
  final String clave;
}

/// Usuario de la sesión (`GET /auth/me`, `user` del login).
@immutable
class Usuario {
  const Usuario({
    required this.id,
    required this.nombre,
    required this.username,
    required this.rol,
    required this.estado,
    this.apellido,
    this.email,
    this.empleadoId,
    this.roles = const [],
    this.permisos = const [],
  });

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
    id: j.integer('id'),
    nombre: j.str('nombre'),
    apellido: j.strOrNull('apellido'),
    username: j.str('username'),
    email: j.strOrNull('email'),
    rol: j.str('rol'),
    estado: j.str('estado'),
    empleadoId: j.intOrNull('empleadoId'),
    roles: j.objects('roles').map(RolUsuario.fromJson).toList(),
    permisos: j.strings('permisos'),
  );

  /// ID del usuario (no es el del empleado).
  final int id;
  final String nombre;
  final String? apellido;
  final String username;
  final String? email;

  /// `ADMIN`, `USUARIO` o `VERIFICADOR`.
  final String rol;

  /// `activo`, `inactivo`, `bloqueado` o `pendiente`.
  final String estado;

  /// Empleado vinculado; `null` impide consultar datos personales.
  final int? empleadoId;
  final List<RolUsuario> roles;
  final List<String> permisos;

  String get nombreCompleto => [
    nombre,
    apellido,
  ].whereType<String>().where((s) => s.isNotEmpty).join(' ');

  String get iniciales {
    final partes = nombreCompleto.split(' ').where((s) => s.isNotEmpty);
    return partes.take(2).map((s) => s[0]).join().toUpperCase();
  }

  bool get activo => estado == 'activo';

  bool puede(PermisoVacaciones permiso) => permisos.contains(permiso.clave);

  /// `vacaciones.personales.*` si tiene todos; si no, la lista abreviada.
  String get resumenPermisos {
    final propios = PermisoVacaciones.values.where(puede).toList();
    if (propios.isEmpty) return 'Sin permisos de vacaciones';
    if (propios.length == PermisoVacaciones.values.length) {
      return 'vacaciones.personales.*';
    }
    return propios.map((p) => p.name).join(' · ');
  }

  /// Nombres de rol visibles ("Empleado móvil").
  String get nombreRoles =>
      roles.isEmpty ? rol : roles.map((r) => r.nombre).join(', ');
}

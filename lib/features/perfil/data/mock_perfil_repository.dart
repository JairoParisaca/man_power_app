import '../domain/perfil_repository.dart';
import '../domain/recordatorios.dart';

class MockPerfilRepository implements PerfilRepository {
  Recordatorios _recordatorios = const Recordatorios(
    entradaManana: true,
    almuerzo: true,
    estadoVacaciones: true,
  );

  @override
  Future<Recordatorios> obtenerRecordatorios() async => _recordatorios;

  @override
  Future<void> guardarRecordatorios(Recordatorios recordatorios) async {
    _recordatorios = recordatorios;
  }
}

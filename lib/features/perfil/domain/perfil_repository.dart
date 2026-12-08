import 'recordatorios.dart';

abstract interface class PerfilRepository {
  Future<Recordatorios> obtenerRecordatorios();

  Future<void> guardarRecordatorios(Recordatorios recordatorios);
}

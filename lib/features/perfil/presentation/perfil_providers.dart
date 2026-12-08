import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import '../data/local_perfil_repository.dart';
import '../domain/perfil_repository.dart';
import '../domain/recordatorios.dart';

final perfilRepositoryProvider = Provider<PerfilRepository>(
  (ref) => LocalPerfilRepository(ref.watch(sharedPreferencesProvider)),
);

class RecordatoriosController extends AsyncNotifier<Recordatorios> {
  PerfilRepository get _repo => ref.read(perfilRepositoryProvider);

  @override
  Future<Recordatorios> build() => _repo.obtenerRecordatorios();

  /// Actualización optimista: cambia la UI al instante y guarda en segundo plano.
  Future<void> actualizar(Recordatorios Function(Recordatorios) cambio) async {
    final actual = state.value;
    if (actual == null) return;
    final nuevo = cambio(actual);
    state = AsyncData(nuevo);
    try {
      await _repo.guardarRecordatorios(nuevo);
    } catch (e, st) {
      state = AsyncError(e, st);
      state = AsyncData(actual);
    }
  }
}

final recordatoriosProvider =
    AsyncNotifierProvider<RecordatoriosController, Recordatorios>(
      RecordatoriosController.new,
    );

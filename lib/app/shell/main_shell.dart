import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/theme/tokens/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import '../../features/perfil/presentation/recordatorios_sync.dart';
import '../../features/vacaciones/presentation/solicitar_vacaciones_sheet.dart';
import '../../shared/presentation/refrescar.dart';
import '../router/app_destinations.dart';

/// Contenedor de las pestañas principales con la barra inferior translúcida.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  late final AppLifecycleListener _ciclo;

  StatefulNavigationShell get navigationShell => widget.navigationShell;

  @override
  void initState() {
    super.initState();
    // Al volver a la app se revisa el día de negocio y se recargan los
    // datos en uso (así se detectan cambios de estado de las solicitudes
    // para su aviso).
    _ciclo = AppLifecycleListener(onResume: () => refrescarTodo(ref));
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  void _irA(int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(recordatoriosSyncProvider);
    // La acción central (+) se inserta a la mitad de las pestañas.
    final mitad = (appDestinations.length / 2).ceil();
    final items = <Widget>[
      for (final (i, d) in appDestinations.indexed) ...[
        if (i == mitad) const _AccionCentral(),
        Expanded(
          child: _NavItem(
            destination: d,
            selected: i == navigationShell.currentIndex,
            onTap: () => _irA(i),
          ),
        ),
      ],
    ];

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: GlassSurface(
        border: Border(
          top: BorderSide(color: context.colors.outlineVariant, width: 0.5),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: Row(children: items),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final AppDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.colors.primary
        : context.colors.onSurfaceVariant;
    // excludeSemantics oculta el toque del hijo: la acción se declara aquí
    // para que TalkBack y VoiceOver puedan activar la pestaña.
    return Semantics(
      selected: selected,
      label: destination.label,
      excludeSemantics: true,
      button: true,
      onTap: onTap,
      child: TapScale(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? destination.selectedIcon : destination.icon,
                size: 22,
                color: color,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelSmall?.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botón circular "+" para solicitar vacaciones desde cualquier pestaña.
class _AccionCentral extends StatelessWidget {
  const _AccionCentral();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Expanded(
      child: Center(
        heightFactor: 1,
        child: TapScale(
          semanticLabel: 'Solicitar vacaciones',
          onTap: () => showSolicitarVacacionesSheet(context),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.primary,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Icon(Icons.add_rounded, size: 24, color: colors.onPrimary),
          ),
        ),
      ),
    );
  }
}

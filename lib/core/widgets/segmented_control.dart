import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/tokens/app_spacing.dart';
import 'tap_scale.dart';

class Segment<T> {
  const Segment({required this.value, required this.label});
  final T value;
  final String label;
}

/// Control segmentado tipo píldora (estilo iOS) con indicador animado.
class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<Segment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final index = segments
        .indexWhere((s) => s.value == selected)
        .clamp(0, segments.length - 1);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: AppRadius.fullAll,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth / segments.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: AppMotion.surfaceEnter,
                curve: AppMotion.enterCurve,
                left: w * index,
                top: 0,
                bottom: 0,
                width: w,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLowest,
                    borderRadius: AppRadius.fullAll,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final s in segments)
                    Expanded(
                      child: Semantics(
                        selected: s.value == selected,
                        child: TapScale(
                          onTap: () => onChanged(s.value),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                              horizontal: AppSpacing.xs,
                            ),
                            child: AnimatedDefaultTextStyle(
                              duration: AppMotion.stateChange,
                              style: context.text.labelMedium!.copyWith(
                                color: s.value == selected
                                    ? colors.onSurface
                                    : colors.onSurfaceVariant,
                              ),
                              child: Text(
                                s.label,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/tokens/app_spacing.dart';

/// Selector de fecha nativo según la plataforma: rueda de Cupertino en iOS y
/// calendario de Material en Android.
Future<DateTime?> showAdaptiveDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,

  /// Días que se pueden elegir (p. ej. solo hábiles). En iOS, si la rueda
  /// queda en un día no permitido, se toma el siguiente que sí lo esté.
  bool Function(DateTime)? selectableDayPredicate,

  /// Título del selector (p. ej. "Primer día").
  String? helpText,
  String confirmText = 'Listo',
}) async {
  final platform = Theme.of(context).platform;
  if (platform != TargetPlatform.iOS && platform != TargetPlatform.macOS) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      selectableDayPredicate: selectableDayPredicate,
      helpText: helpText,
      confirmText: confirmText,
      cancelText: 'Cancelar',
    );
  }

  var selected = initialDate;
  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (ctx) {
      final colors = ctx.colors;
      return Container(
        height: 300,
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        color: colors.surface,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(
                      'Cancelar',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ),
                  if (helpText != null)
                    Flexible(
                      child: Text(
                        helpText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ctx.text.titleSmall,
                      ),
                    ),
                  CupertinoButton(
                    onPressed: () {
                      var d = selected;
                      while (selectableDayPredicate != null &&
                          !selectableDayPredicate(d) &&
                          d.isBefore(lastDate)) {
                        d = DateTime(d.year, d.month, d.day + 1);
                      }
                      Navigator.of(ctx).pop(d);
                    },
                    child: Text(
                      confirmText,
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: CupertinoTheme(
                  data: CupertinoThemeData(brightness: colors.brightness),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: initialDate,
                    minimumDate: firstDate,
                    maximumDate: lastDate,
                    onDateTimeChanged: (d) => selected = d,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}


import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/vocabloom_theme.dart';
import 'tactile_components.dart';

/// Selected direction and question count returned by [showSessionSetupSheet].
@immutable
class SessionSetupChoice {
  const SessionSetupChoice({
    required this.direction,
    required this.questionCount,
  });

  final String direction;
  final int questionCount;
}

class _CountPreset {
  const _CountPreset(this.count, this.label);

  final int count;
  final String label;
}

/// Opens a minimal bottom sheet to pick question count (10 / 15 / 25) and,
/// when [includeDirection] is true, 1-tap start by direction.
Future<SessionSetupChoice?> showSessionSetupSheet(
  BuildContext context, {
  required String title,
  String currentDefault = 'mixed',
  int initialCount = 15,
  int? maxAvailable,
  bool includeDirection = true,
  bool includeCount = true,
}) {
  final presets = _buildCountPresets(maxAvailable);
  var selectedCount = presets.any((p) => p.count == initialCount)
      ? initialCount
      : presets
            .reduce(
              (a, b) =>
                  (a.count - initialCount).abs() <=
                      (b.count - initialCount).abs()
                  ? a
                  : b,
            )
            .count;

  return showModalBottomSheet<SessionSetupChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: VocabloomPalette.of(context).surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) {
      final palette = VocabloomPalette.of(ctx);

      const options = [
        ('en_to_id', 'Inggris → Indonesia'),
        ('id_to_en', 'Indonesia → Inggris'),
        ('mixed', 'Campuran (EN ↔ ID)'),
      ];

      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: palette.textPrimary,
                    ),
                  ),
                  if (includeCount) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Jumlah Soal',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (var i = 0; i < presets.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _CountChip(
                              chipKey: Key('session_count_${presets[i].count}'),
                              label: presets[i].label,
                              selected: selectedCount == presets[i].count,
                              onTap: () => setSheetState(
                                () => selectedCount = presets[i].count,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                  ] else
                    const SizedBox(height: 14),
                  if (includeDirection)
                    ...options.map((opt) {
                      final isDefault = opt.$1 == currentDefault;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: isDefault
                              ? VocabloomColors.primaryBlue.withValues(
                                  alpha: palette.isDark ? 0.16 : 0.06,
                                )
                              : palette.surfaceSoft,
                          borderRadius: BorderRadius.circular(15),
                          child: InkWell(
                            key: Key('direction_opt_${opt.$1}'),
                            borderRadius: BorderRadius.circular(15),
                            onTap: () => Navigator.pop(
                              ctx,
                              SessionSetupChoice(
                                direction: opt.$1,
                                questionCount: selectedCount,
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 15,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: isDefault
                                      ? VocabloomColors.primaryBlue.withValues(
                                          alpha: 0.45,
                                        )
                                      : palette.border,
                                  width: isDefault ? 1.4 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      opt.$2,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: isDefault
                                            ? VocabloomColors.primaryBlue
                                            : palette.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                    color: isDefault
                                        ? VocabloomColors.primaryBlue
                                        : palette.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    })
                  else ...[
                    Text(
                      'Dengarkan pelafalan bahasa Inggris, lalu pilih arti Indonesianya.',
                      style: TextStyle(
                        fontSize: 13,
                        color: palette.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TactileButton(
                      key: const Key('session_start_audio_btn'),
                      onPressed: () => Navigator.pop(
                        ctx,
                        SessionSetupChoice(
                          direction: 'en_to_id',
                          questionCount: selectedCount,
                        ),
                      ),
                      child: Text('Mulai Kuis ($selectedCount Soal)'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

List<_CountPreset> _buildCountPresets(int? maxAvailable) {
  const baseCounts = [10, 15, 25];
  if (maxAvailable == null || maxAvailable >= 25) {
    return [for (final c in baseCounts) _CountPreset(c, '$c soal')];
  }
  final available = math.max(1, maxAvailable);
  final presets = <_CountPreset>[
    for (final c in baseCounts)
      if (c < available) _CountPreset(c, '$c soal'),
    _CountPreset(available, 'Semua ($available)'),
  ];
  return presets;
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.chipKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key chipKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return Material(
      color: selected ? palette.blueTint : palette.surfaceSoft,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: chipKey,
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? VocabloomColors.primaryBlue : palette.border,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected
                  ? VocabloomColors.primaryBlue
                  : palette.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a minimal 1-tap bottom sheet to choose study/quiz direction and start immediately.
Future<String?> showDirectionPickerSheet(
  BuildContext context, {
  required String title,
  String currentDefault = 'mixed',
}) async {
  final choice = await showSessionSetupSheet(
    context,
    title: title,
    currentDefault: currentDefault,
    includeCount: false,
  );
  return choice?.direction;
}

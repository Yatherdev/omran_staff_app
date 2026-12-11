import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/staff_type.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'production_actions_screens.dart';
import 'production_repository.dart';

// ---------------------------------------------------------------------------
// P-03 المراحل
// ---------------------------------------------------------------------------

class ProductionStagesScreen extends ConsumerWidget {
  const ProductionStagesScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(productionOrderProvider(orderId));
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'المراحل',
      loadingRows: 5,
      onClose: staffClose(context),
      subtitleOf: (m) =>
          '${(m['order'] as Map)['order_number']} · ${m['customer_name'] ?? ''}',
      children: (m) {
        final defs = m['stage_defs'] as List? ?? const [];
        final stageByKey = m['stage_by_key'] as Map? ?? const {};
        final photoCount = m['photo_count_by_stage'] as Map? ?? const {};
        final names = m['stage_names'] as Map? ?? const {};
        // next stage = first def without a recorded stage
        String? nextKey;
        for (final def in defs) {
          final key = (def as Map)['key'] as String;
          if (!stageByKey.containsKey(key)) {
            nextKey = key;
            break;
          }
        }
        final allDone = nextKey == null;
        return [
          StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final def in defs)
                    Builder(builder: (_) {
                      final key = (def as Map)['key'] as String;
                      final st = stageByKey[key] as Map?;
                      final isNext = key == nextKey;
                      final done = st != null;
                      final sid = st?['id']?.toString() ?? '';
                      final photos = photoCount[sid] ?? 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              done
                                  ? Icons.check_circle
                                  : isNext
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                              size: 18,
                              color: done
                                  ? const Color(0xFF3E7C4F)
                                  : isNext
                                      ? const Color(0xFFB7791F)
                                      : const Color(0xFF8A7C6F),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(names[key]?.toString() ?? key,
                                      style: StaffText.cardTitle),
                                  Text(
                                    done
                                        ? '${st['happened_on']} · $photos صور'
                                        : isNext
                                            ? 'المرحلة الجاية'
                                            : 'مستنية',
                                    style: StaffText.cardKey,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'كل مرحلة بتتسجل مرة واحدة وبالترتيب · الصور بتوصل للعميل مع المرحلة.',
            ),
            const SizedBox(height: 16),
            if (!allDone && nextKey != null)
              StaffButton(
                label: 'سجّل ${names[nextKey] ?? nextKey}',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProductionRecordStageScreen(
                      orderId: orderId,
                      stageKey: nextKey!,
                      stageName: names[nextKey]?.toString() ?? nextKey!,
                    ),
                  ),
                ),
              )
            else
              const StaffNote(
                kind: StaffNoteKind.green,
                text: 'كل المراحل اتسجلت.',
              ),
            const SizedBox(height: 12),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'سجّل تأخير',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ProductionDelayScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'إعادة تصنيع',
                  kind: StaffButtonKind.tertiary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ProductionRemakeScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
            ]),
        ];
      },
    );
  }

  static void _noop() {}
}


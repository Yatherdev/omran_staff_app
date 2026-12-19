import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_toast.dart';
import 'employee_repository.dart';

/// طلبات التحقق: عروض أسعار مستنية مراجعة نهائية من الموظف.
class EmployeeVerificationScreen extends ConsumerWidget {
  const EmployeeVerificationScreen({super.key});

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    VerificationItem v,
  ) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تم التحقق'),
        content: TextField(
          controller: c,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'ملاحظة (اختياري) — بتتسجل مع الحل',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await resolveVerification(v.id, c.text.trim());
      ref.invalidate(verificationsProvider);
      if (context.mounted) {
        staffToast(context, 'اتحل', kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(verificationsProvider);
    return StaffAsyncScaffold<List<VerificationItem>>(
      value: async,
      title: 'طلبات التحقق',
      subtitle: 'عروض سعر مستنية مراجعة',
      loadingRows: 4,
      onRetry: () => ref.invalidate(verificationsProvider),
      children: (list) => [
        StaffCountRow(span: staffCountSpan(context, [
          ('${list.length} مستني', true),
        ])),
        if (list.isEmpty)
          const StaffEmptyState(title: 'مفيش طلبات تحقق مستنية')
        else
          for (final v in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: StaffCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'طلب ${v.orderNumber}',
                            style: StaffText.of(context).cardTitle,
                          ),
                        ),
                        StaffStatusChip(
                          label: 'تحقق',
                          tone: StaffChipTone.amber,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'طلبها: ${v.requestedBy} · إصدار ${v.versionNo} · '
                      '${formatEgpAr(v.total)}',
                      style: StaffText.of(context).cardBody,
                    ),
                    if (v.createdAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'منذ ${formatDateAr(v.createdAt!.toIso8601String())} · ${formatTimeAr(v.createdAt!.toIso8601String())}',
                        style: StaffText.of(context).timelineTime,
                      ),
                    ],
                    const SizedBox(height: 10),
                    StaffButton(
                      label: 'تم التحقق',
                      kind: StaffButtonKind.secondary,
                      onPressed: () => _resolve(context, ref, v),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

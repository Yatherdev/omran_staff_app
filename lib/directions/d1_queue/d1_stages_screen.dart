// اتجاه ١ — المراحل: عمودين (المسار والمرحلة الجاية) و(الطلب + إجراءات + سياسة).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_order_screen.dart';
import 'd1_split.dart';
import 'd1_states.dart';
import 'd1_unit_screen.dart';
import 'd1_tokens.dart';
import 'd1_production_record_stage_screen.dart';
import 'd1_widgets.dart';

class D1StagesScreen extends ConsumerWidget {
  const D1StagesScreen({super.key, required this.orderId});

  final String orderId;

  /// وحدات الطلب: واحدة → بتفتح على طول، أكتر → اختيار.
  Future<void> _openUnits(BuildContext context, WidgetRef ref) async {
    final data = await ref.read(employeeOrderUnitsProvider(orderId).future);
    final units = data.units;
    if (!context.mounted) return;
    if (units.isEmpty) {
      staffToast(context, 'الطلب مالوش وحدات لسه', kind: StaffToastKind.info);
      return;
    }
    var unitId = units.first.id;
    if (units.length > 1) {
      final picked = await showModalBottomSheet<String>(
        context: context,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final u in units)
                ListTile(
                  title: Text(u.name),
                  subtitle: Text(u.sizeText),
                  onTap: () => Navigator.of(ctx).pop(u.id),
                ),
            ],
          ),
        ),
      );
      if (picked == null) return;
      unitId = picked;
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => D1UnitScreen(orderId: orderId, unitId: unitId),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المراحل'),
      onRefresh: () async {
        ref.invalidate(employeeOrderDetailProvider(orderId));
        try {
          await ref.read(employeeOrderDetailProvider(orderId).future);
        } catch (_) {
          // الخطأ بيظهر في حالة الشاشة نفسها.
        }
      },
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          final steps = D1OrderScreen.stepsOf(o.status);
          final current = steps.indexWhere((s) => s.state == D1StepState.current);
          // قبل التعاقد مفيش مرحلة شغالة (current = -1)، فالجاية هي الأولى.
          final next = steps.isEmpty
              ? null
              : current < 0
                  ? steps.first.label
                  : current < steps.length - 1
                      ? steps[current + 1].label
                      : null;
          return Column(
            children: [
              Expanded(
                child: D1Split(
                  primary: [
                    const D1SectionTitle(title: 'مسار الطلب', hint: '٥ مراحل'),
                    D1Card(child: D1StepRail(steps: steps)),
                    const D1SectionTitle(title: 'المرحلة الحالية واللي بعدها'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                            label: 'الحالية',
                            value: current >= 0
                                ? steps[current].label
                                : 'لسه ما بدأتش',
                            strong: true,
                          ),
                          D1Row(label: 'اللي بعدها', value: next ?? 'آخر مرحلة'),
                          D1Row(label: 'الحالة في القاعدة', value: statusLabelAr(o.status)),
                        ],
                      ),
                    ),
                  ],
                  secondary: [
                    D1OrderContext(
                      total: o.total,
                      paid: o.paid,
                      status: statusLabelAr(o.status),
                      customerName: o.customerName,
                      actions: [
                        // تسجيل المرحلة محتاج publish_stage_photos — الأدوار
                        // اللي مش معاها المفتاح بتشوف المراحل للقراءة بس.
                        if (staffSessionNow(ref)
                                ?.can('publish_stage_photos') ??
                            false)
                          ('سجّل المرحلة', Icons.playlist_add_check,
                            () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => D1ProductionRecordStageScreen(
                                        orderId: orderId),
                                  ),
                                )),
                        ('شوف الوحدات', Icons.inventory_2_outlined,
                            () => _openUnits(context, ref)),
                      ],
                      note: 'لما تسجل مرحلة، العميل بيشوف التحديث في تطبيقه — من غير مكالمة.',
                    ),
                  ],
                ),
              ),
              D1NextAction(
                cta: 'سجّل المرحلة',
                action: next == null ? 'الطلب خلص' : 'سجّل مرحلة «$next»',
                reason: next == null ? 'مفيش مرحلة بعد كده' : 'لما تسجلها العميل بيشوف التحديث',
                onPressed: next == null
                    ? null
                    : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                D1ProductionRecordStageScreen(orderId: orderId),
                          ),
                        ),
              ),
            ],
          );
        },
      ),
    );
  }
}

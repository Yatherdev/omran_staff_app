// اتجاه ١ — أمر إنتاج: المرحلة، اللي بعدها، والصور اللي هتوصل للعميل.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_order_screen.dart';
import 'd1_split.dart';
import 'd1_tokens.dart';
import 'd1_states.dart';
import 'd1_delivery_screen.dart';
import 'd1_production_delay_screen.dart';
import 'd1_production_remake_screen.dart';
import 'd1_production_record_stage_screen.dart';
import 'd1_widgets.dart';
import '../../../core/formatters.dart';
import '../../../core/num_parse.dart';

class D1ProductionOrderScreen extends ConsumerWidget {
  const D1ProductionOrderScreen({super.key, required this.orderId});

  final String orderId;

  /// تسجيل مرحلة من نفس الطلب — الشاشة اللي بتاخد الصورة والملاحظة.
  void _openStage(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => D1ProductionRecordStageScreen(orderId: orderId),
    ),
  );

  /// تسجيل تأخير — بيفتح شاشة التأخير بنفس الطلب.
  void _openDelay(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => D1ProductionDelayScreen(orderId: orderId),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(productionOrderProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'أمر إنتاج'),
      body: order.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(productionOrderProvider(orderId)),
        ),
        data: (m) {
          final o = (m['order'] as Map?) ?? const {};
          // المرحلة = آخر صف في order_stages، باسمه العربي.
          final stage = d1CurrentStageAr(m);
          final customer = (m['customer_name'] ?? '').toString();
          final number = (o['order_number'] ?? '').toString();
          final status = (o['status'] ?? '').toString();
          final steps = D1OrderScreen.stepsOf((o['status'] ?? '').toString());
          // مفيش صف مرحلة مسجّل؟ نعرض المرحلة اللي الشريط بيعلم عليها،
          // عشان العنوان والشريط ما يتناقضوش.
          final stepLabel = steps
              .where((s) => s.state == D1StepState.current)
              .map((s) => s.label)
              .join();
          final stageHint = stage.isNotEmpty
              ? stage
              : (stepLabel.isEmpty ? 'مش محددة' : stepLabel);
          return Column(
            children: [
              Expanded(
                child: D1Split(
                  primary: [
                    D1SectionTitle(title: 'المرحلة', hint: stageHint),
                    D1Card(child: D1StepRail(steps: steps)),
                    const D1SectionTitle(title: 'اللي محتاج تعمله'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                            label: 'صوّر الشغل',
                            value: 'الصور بتروح للعميل',
                            strong: true,
                          ),
                          D1Row(label: 'سجّل المرحلة', value: 'بعد التصوير'),
                          D1Row(
                            label: 'لو فيه تأخير',
                            value: 'سجّله بتاريخ جديد',
                          ),
                        ],
                      ),
                    ),
                  ],
                  secondary: [
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'العميل', value: customer),
                          D1Row(label: 'رقم الطلب', value: number, ltr: true),
                        ],
                      ),
                    ),
                    // اللي النجار بيعمله لازم يبقى قدامه: المقاس والخامة
                    // والرسومات — قبل كده الشاشة كانت بتقول مراحل بس.
                    ..._specsBlocks(context, m),
                    D1QuickActions(
                      actions: [
                        (
                          'سجّل مرحلة',
                          Icons.playlist_add_check,
                          () => _openStage(context),
                        ),
                        (
                          'سجّل تأخير',
                          Icons.schedule,
                          () => _openDelay(context),
                        ),
                        (
                          'ارفع صور المرحلة',
                          Icons.add_a_photo_outlined,
                          () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => D1ProductionRecordStageScreen(
                                orderId: orderId,
                              ),
                            ),
                          ),
                        ),
                        // التسليم بيتم من هنا كمان، مش من شاشة الطلب بس.
                        if (status == 'ready_for_delivery')
                          (
                            'التسليم',
                            Icons.local_shipping_outlined,
                            () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    D1DeliveryScreen(orderId: orderId),
                              ),
                            ),
                          ),
                        // إعادة التصنيع: الوحدة رجعت للورشة.
                        (
                          'إعادة تصنيع',
                          Icons.restart_alt,
                          () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  D1ProductionRemakeScreen(orderId: orderId),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              D1NextAction(
                cta: 'سجّل المرحلة',
                action: 'صوّر وسجّل المرحلة',
                reason: 'العميل بيشوف الصور والتحديث',
                onPressed: () => _openStage(context),
              ),
            ],
          );
        },
      ),
    );
  }

  /// المقاسات والخامات والرسومات اللي في الطلب — من غير أي رقم مخترع:
  /// اللي مش موجود في البيانات بيتقال «مش محدد».
  List<Widget> _specsBlocks(BuildContext context, Map<String, dynamic> m) {
    final o = (m['order'] as Map?) ?? const {};
    String cm(Object? v) {
      final n = numOrNull(v);
      if (n == null || n <= 0) return '';
      return formatNumberAr(n.round());
    }

    final w = cm(o['width_cm']);
    final d = cm(o['depth_cm']);
    final h = cm(o['height_cm']);
    final dims = [w, d, h].every((x) => x.isEmpty)
        ? ''
        : [w, d, h].map((x) => x.isEmpty ? '—' : x).join(' × ');
    final area = (o['area_text'] ?? '').toString().trim();
    final note = (o['notes'] ?? '').toString().trim();
    final choices = (m['material_choices'] as List?) ?? const [];
    final drawings = (m['drawings'] as List?) ?? const [];

    return [
      const D1SectionTitle(title: 'المقاسات', hint: 'سم'),
      D1Card(
        child: Column(
          children: [
            D1Row(
              label: 'المقاس',
              value: dims.isEmpty ? 'مش محدد' : dims,
              ltr: dims.isNotEmpty,
              strong: dims.isNotEmpty,
            ),
            if (area.isNotEmpty) D1Row(label: 'المساحة', value: area),
            if (note.isNotEmpty) D1Row(label: 'ملاحظة العميل', value: note),
          ],
        ),
      ),
      const D1SectionTitle(title: 'الخامات', hint: 'اللي العميل اختاره'),
      D1Card(
        child: Column(
          children: choices.isEmpty
              ? const [D1Row(label: 'الخامات', value: 'مفيش خامة متسجلة')]
              : [
                  for (final c in choices)
                    D1Row(
                      label: [
                        if (((c as Map)['color_name'] ?? '')
                            .toString()
                            .isNotEmpty)
                          (c['color_name'] ?? '').toString(),
                        if ((c['color_code'] ?? '').toString().isNotEmpty)
                          '(${c['color_code']})',
                      ].join(' '),
                      value: [
                        if ((c['manufacturer_name'] ?? '')
                            .toString()
                            .isNotEmpty)
                          (c['manufacturer_name'] ?? '').toString(),
                        if (c['sample_requested'] == true) 'عينة',
                      ].join(' · '),
                    ),
                ],
        ),
      ),
      const D1SectionTitle(title: 'الرسومات', hint: 'اللي العميل رفعه'),
      D1Card(
        child: Column(
          children: drawings.isEmpty
              ? const [D1Row(label: 'الرسومات', value: 'مفيش رسومات مرفوعة')]
              : [
                  D1Row(
                    label: 'عدد الرسومات',
                    value: formatNumberAr(drawings.length),
                    strong: true,
                  ),
                  for (final p in drawings)
                    D1Row(
                      label: ((p as Map)['kind'] ?? 'صورة').toString(),
                      value: ((p['note'] ?? '').toString().trim().isEmpty
                          ? 'مرفوعة'
                          : (p['note'] ?? '').toString()),
                    ),
                ],
        ),
      ),
    ];
  }
}

part of 'employee_comm_screens.dart';

// ---------------------------------------------------------------------------
// E-22 / E-23 الشكاوى
// ---------------------------------------------------------------------------

/// مسارات صور الشكوى من `photo_paths` (jsonb مصفوفة نصوص).
/// بيتجاهل أي قيمة مش نص أو فاضية، عشان صف قديم أو ناقص ما يكسرش الشاشة.
List<String> complaintPhotoPaths(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final p in raw)
      if (p is String && p.trim().isNotEmpty) p.trim(),
  ];
}

class EmployeeComplaintsScreen extends ConsumerWidget {
  const EmployeeComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final complaints = ref.watch(employeeComplaintsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: complaints,
      title: 'المشاكل والشكاوى',
      subtitle: 'شكاوى الطلبات',
      loadingRows: 4,
      onRetry: () => ref.invalidate(employeeComplaintsProvider),
      children: (list) => [
          StaffCountRow(span: staffCountSpan(context, [
            ('${list.length} شكاوى', true),
          ])),
          if (list.isEmpty)
            const StaffEmptyState(title: 'مفيش شكاوى')
          else
            for (final c in list)
              StaffCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StaffLtrText(c['order_number']?.toString() ?? '—',
                            style: StaffText.of(context).tableCode),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(complaintKindAr(c['kind']?.toString()),
                              style: StaffText.of(context).tableName,
                              overflow: TextOverflow.ellipsis),
                        ),
                        StaffStatusChip(
                          label: complaintStatusAr(c['status']?.toString()),
                          tone: c['status'] == 'open'
                              ? StaffChipTone.red
                              : c['status'] == 'resolved'
                                  ? StaffChipTone.green
                                  : StaffChipTone.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(c['description']?.toString() ?? '',
                        style: StaffText.of(context).cardBody,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                    if (complaintPhotoPaths(c['photo_paths']).isNotEmpty) ...[
                      const SizedBox(height: 10),
                      StaffRemotePhotoGrid(
                        paths: complaintPhotoPaths(c['photo_paths']),
                        bucket: 'complaint-media',
                        crossAxisCount: 3,
                      ),
                    ],
                    if ((c['staff_note'] as String?)?.isNotEmpty ?? false) ...[
                      const SizedBox(height: 6),
                      Text('ردّك: ${c['staff_note']}', style: StaffText.of(context).cardKey),
                    ],
                    if (c['status'] != 'closed') ...[
                      const SizedBox(height: 10),
                      StaffButtonRow(children: [
                        StaffButton(
                          label: 'قيد المعالجة',
                          kind: StaffButtonKind.secondary,
                          onPressed: c['status'] == 'in_progress'
                              ? null
                              : () =>
                                  _updateComplaint(context, ref, c, 'in_progress'),
                        ),
                        StaffButton(
                          label: 'اتحلّت',
                          onPressed: () =>
                              _updateComplaint(context, ref, c, 'resolved'),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
      ],
    );
  }

}

/// تحديث شكوى: بيسأل على رد مكتوب (إجباري عند الحل) وبينادي الـ RPC.
Future<void> _updateComplaint(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> c,
  String status,
) async {
  final note = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(switch (status) {
        'in_progress' => 'ابدأ المعالجة',
        'resolved' => 'اعتبرها اتحلّت',
        _ => 'تحديث الشكوى',
      }),
      content: TextField(
        controller: note,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'اكتب للعميل إيه اللي اتعمل — إجباري لو بتحلها',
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
    await staffUpdateComplaint(
      complaintId: c['id'].toString(),
      status: status,
      note: note.text.trim().isEmpty ? null : note.text.trim(),
    );
    ref.invalidate(employeeComplaintsProvider);
    if (context.mounted) {
      staffToast(context, 'اتحدّثت الشكوى', kind: StaffToastKind.ok);
    }
  } catch (e) {
    if (context.mounted) {
      staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
    }
  }
}

// ---------------------------------------------------------------------------
// E-25 العميل
// ---------------------------------------------------------------------------

class EmployeeCustomerScreen extends ConsumerWidget {
  const EmployeeCustomerScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    final o = detail.valueOrNull?.order;
    final customerId = detail.valueOrNull?.customerId ?? '';
    final priorCount = customerId.isEmpty
        ? null
        : ref.watch(customerPriorOrdersProvider(
            (customerId: customerId, orderId: orderId)));
    return StaffAsyncScaffold<EmployeeOrderDetail>(
      value: detail,
      title: 'العميل',
      subtitle: o?.customerName ?? '',
      loadingRows: 3,
      onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
      children: (d) => [
          StaffKeyValueCard(
            title: 'العميل',
            rows: [
              StaffKeyValue(label: 'الاسم', value: d.order.customerName),
              StaffKeyValue(label: 'الموبايل', value: d.phone),
              StaffKeyValue(label: 'المدينة', value: d.order.areaText),
              StaffKeyValue(
                  label: 'طلبات سابقة', value: _priorOrdersText(priorCount)),
            ],
          ),
          const SizedBox(height: 16),
          StaffButton(
            label: 'افتح المحادثة',
            kind: StaffButtonKind.secondary,
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => EmployeeChatScreen(orderId: orderId),
            )),
          ),
      ],
    );
  }

}
/// «٣ طلبات» / «طلب واحد» / «مفيش» / «—» لو لسه بنقرا أو القراءة فشلت.
String _priorOrdersText(AsyncValue<int>? count) {
  if (count == null) return '—';
  return count.when(
    data: (n) => switch (n) {
      0 => 'مفيش',
      1 => 'طلب واحد',
      2 => 'طلبين',
      _ => '${formatNumberAr(n)} طلبات',
    },
    loading: () => '…',
    error: (_, __) => '—',
  );
}

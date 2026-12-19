import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_labels.dart';
import '../staff_toast.dart';
import '../manager/manager_repository.dart';

/// نقل الطلب لحالة تانية — شاشة الموظف.
///
/// المدير متفرج على الطلبات، ومفيش أي مكان في شاشاته بيفتح الشاشة دي.
class EmployeeStatusChangeScreen extends ConsumerStatefulWidget {
  const EmployeeStatusChangeScreen(
      {super.key,
      required this.orderId,
      required this.currentStatus,
      this.blockedTargets = const <String>{}});
  final String orderId;
  final String currentStatus;

  /// حالات مش مسموح تغييرها من الشاشة دي (التسليم بيتسجل من شاشة التسليم).
  final Set<String> blockedTargets;

  @override
  ConsumerState<EmployeeStatusChangeScreen> createState() =>
      _EmployeeStatusChangeScreenState();
}

class _EmployeeStatusChangeScreenState
    extends ConsumerState<EmployeeStatusChangeScreen> {
  String? _to;
  final _reason = TextEditingController();
  bool _busy = false;

  /// Allowed next states per transition_request_status machine.
  static const _allowed = {
    'submitted': ['in_review', 'awaiting_customer', 'cancelled'],
    'in_review': ['awaiting_customer', 'quoted', 'cancelled'],
    'awaiting_customer': ['in_review', 'quoted', 'cancelled'],
    'quoted': ['negotiating', 'awaiting_contract', 'in_review', 'cancelled'],
    'negotiating': ['quoted', 'awaiting_contract', 'cancelled'],
    'verification_requested': ['awaiting_contract', 'quoted', 'cancelled'],
    'awaiting_contract': ['contracted', 'cancelled'],
    'contracted': ['in_production', 'cancelled'],
    'in_production': ['ready_for_delivery', 'cancelled'],
    'ready_for_delivery': ['delivered'],
    'delivered': ['closed'],
  };

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = (_allowed[widget.currentStatus] ?? const <String>[])
        .where((s) => !widget.blockedTargets.contains(s))
        .toList();
    final d = ref.watch(managerOrderProvider(widget.orderId));
    final m0 = d.valueOrNull ?? const {};
    final o0 = m0['order'] as Map? ?? const {};
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'تغيير الحالة',
      subtitle: o0['order_number']?.toString() ?? '',
      loadingRows: 3,
      children: (m) {
        final history = m['history'] as List? ?? const [];
        return [
            if (history.isNotEmpty)
              StaffTable(
                columns: const [
                  StaffTableColumn(header: 'الحالة', flex: 2),
                  StaffTableColumn(header: 'التاريخ', flex: 3),
                ],
                rows: [
                  for (final h in history)
                    [
                      staffCellText(context, statusLabelAr((h as Map)['to_status'])),
                      staffCellText(context, 
                          '${formatDateArOr(h['created_at']?.toString())} · ${(h['profiles'] as Map?)?['full_name'] ?? ''}'),
                    ],
                ],
              ),
            const SizedBox(height: 16),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الحالة الجديدة', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in options)
                        StaffChip(
                          label: statusLabelAr(s),
                          selected: _to == s,
                          onTap: () => setState(() => _to = s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _reason,
                    decoration: const InputDecoration(
                        hintText: 'السبب (اختياري)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            StaffButton(
              label: 'تأكيد التغيير',
              onPressed: _to == null || _busy
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      try {
                        await staffTransitionRequestStatus(
                            requestId: widget.orderId,
                            to: _to!,
                            reason: _reason.text.trim().isEmpty
                                ? null
                                : _reason.text.trim(),
                          );
                        ref.invalidate(managerOrderProvider(widget.orderId));
                        ref.invalidate(managerOrdersProvider);
                        if (context.mounted) Navigator.of(context).pop();
                      } catch (e) {
                        if (context.mounted) {
                          staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
                        }
                      } finally {
                        if (mounted) setState(() => _busy = false);
                      }
                    },
            ),
        ];
      },
    );
  }

}

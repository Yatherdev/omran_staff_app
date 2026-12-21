// اتجاه ١ — سجل الإجراءات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerAuditScreen extends ConsumerWidget {
  const D1ManagerAuditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(auditLogProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'سجل الإجراءات', subtitle: 'مين عمل إيه وامتى'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(auditLogProvider),
        ),
        data: (raw) {
          final list = _asList(raw);
          if (list.isEmpty) {
            return const D1Empty(title: 'مفيش حاجة هنا', message: 'السجل بيمنع النزاع.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: '${row['actor_name'] ?? row['action'] ?? '—'}',
                  subtitle: [
                    _actionAr('${row['action'] ?? ''}'),
                    _tableAr('${row['table_name'] ?? row['entity'] ?? ''}'),
                    formatDateAr('${row['created_at'] ?? ''}'),
                    formatTimeAr('${row['created_at'] ?? ''}'),
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: '',
                  amount: '',
                  onTap: () => staffToast(context, 'بتفتح الحركة',
                      kind: StaffToastKind.info),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  /// بعض الـproviders بترجّع List وبعضها Map — بنتعامل مع الاتنين.
  static List<Map<String, dynamic>> _asList(dynamic raw) {
    if (raw is List) {
      return [
        for (final r in raw)
          if (r is Map) r.cast<String, dynamic>(),
      ];
    }
    if (raw is Map) {
      for (final v in raw.values) {
        if (v is List) {
          return [
            for (final r in v)
              if (r is Map) r.cast<String, dynamic>(),
          ];
        }
      }
    }
    return const [];
  }

  /// أسماء الحركات بتيجي إنجليزي من القاعدة — بتترجم للعرض.
  static String _actionAr(String action) {
    const map = {
      'staff_record_delivery': 'تسجيل تسليم',
      'staff_record_stage': 'تسجيل مرحلة',
      'staff_approve_proof': 'تأكيد إثبات دفع',
      'staff_reject_proof': 'رفض إثبات دفع',
      'staff_create_quote': 'إنشاء عرض سعر',
      'staff_send_quote': 'إرسال عرض سعر',
      'staff_confirm_booking': 'تأكيد حجز',
      'staff_create_staff': 'إضافة موظف',
      'staff_update_settings': 'تعديل إعدادات',
      'staff_refund': 'استرداد',
      'staff_request_verification': 'طلب توثيق',
    };
    return map[action] ?? (action.isEmpty ? '' : action);
  }

  /// اسم الجدول بالإنجليزي — بنترجمه لأن الموظف مش عارف أسماء الجداول.
  static String _tableAr(String table) => switch (table) {
        'requests' => 'طلبات',
        'quote_versions' || 'quotes' => 'عروض أسعار',
        'payments' => 'دفعات',
        'payment_proofs' => 'إثباتات دفع',
        'delivery_records' => 'تسليمات',
        'bookings' => 'حجوزات',
        'staff_members' => 'فريق',
        'material_colors' => 'خامات',
        'manufacturers' => 'مصانع',
        'app_settings' => 'إعدادات',
        _ => table,
      };

  static String _money(Map<String, dynamic> row) {
    final pay = row['payment'];
    final v = row['total'] ??
        row['total_egp'] ??
        row['amount_egp'] ??
        row['amount'] ??
        row['paid_egp'] ??
        row['price'] ??
        (pay is Map ? pay['amount_egp'] : null);
    if (v is num && v > 0) return formatEgpAr(v);
    return '—';
  }
}

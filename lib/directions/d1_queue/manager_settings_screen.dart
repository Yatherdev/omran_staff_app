// اتجاه ١ — الإعدادات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'manager_settings_edit_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerSettingsScreen extends ConsumerWidget {
  const D1ManagerSettingsScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appConfigProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الإعدادات', subtitle: 'إعدادات التطبيق'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(appConfigProvider),
        ),
        data: (cfg) {
          if (cfg.isEmpty) {
            return const D1Empty(
              title: 'مفيش إعدادات',
              message: 'لسه مفيش مفاتيح في app_config.',
            );
          }
          final keys = cfg.keys.toList()..sort();
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Stat(label: 'عدد الإعدادات', value: formatNumberAr(keys.length)),
              const SizedBox(height: D1.gap),
              for (final k in keys) ...[
                D1RowCard(
                  title: _keyAr(k),
                  subtitle: _preview(k, cfg[k]),
                  // المفتاح اللي محدش بيقراه لازم يبان إنه مش مربوط.
                  status: kUnusedConfigKeys.contains(k) ? 'مش مستخدم' : '',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const D1ManagerSettingsEditScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  static List<Map<String, dynamic>> _rows(dynamic raw) {
    if (raw is List) {
      return [
        for (final r in raw)
          if (r is Map) r.cast<String, dynamic>(),
      ];
    }
    if (raw is Map) {
      return [raw.cast<String, dynamic>()];
    }
    return const [];
  }

  static String _money(Map<String, dynamic> row) {
    final v = row['total'] ?? row['total_egp'] ?? row['amount_egp'] ?? row['margin_egp'] ?? row['revenue'];
    if (v is num && v > 0) return formatEgpAr(v);
    return '—';
  }

  /// المفاتيح اللي اتأكدنا إن مفيش كود بيقراها (اتجاه ١ + الشاشات القديمة + SQL).
  /// بتتعرض بعلامة «مش مستخدم» بدل ما تبان شغالة.
  static const Set<String> kUnusedConfigKeys = {'payment_instructions_ar'};

  /// اسم المفتاح بالعربي — اللي ملهوش اسم بيفضل زي ما هو.
  static String _keyAr(String key) => switch (key) {
        'maintenance_mode' => 'وضع الصيانة',
        'maintenance_message_ar' => 'رسالة الصيانة',
        'min_staff_app_build' => 'أقل نسخة مسموحة للموظفين',
        'late_penalty_percent_per_week' => 'غرامة التأخير الأسبوعية',
        'contract_lead_days' => 'مدة التنفيذ',
        'contract_warranty_months' => 'الضمان',
        'contract_replacement_days' => 'مدة الاستبدال',
        'quote_valid_days' => 'صلاحية العرض',
        'quote_terms_ar' => 'شروط العرض',
        'payment_instructions_ar' => 'تعليمات الدفع للعميل',
        'payment_vodafone_number' => 'رقم فودافون كاش',
        'payment_instapay_address' => 'عنوان إنستاباي',
        'payment_support_whatsapp' => 'واتساب الدعم',
        'payment_workshop_address_ar' => 'عنوان الورشة',
        'payment_workshop_hours_ar' => 'مواعيد الورشة',
        'workshop_name_ar' => 'اسم الورشة',
        'workshop_phone' => 'تليفون الورشة',
        'workshop_phone_2' => 'تليفون الورشة ٢',
        _ => key,
      };

  /// أول ٦٠ حرف من القيمة — النص الكامل في شاشة التعديل.
  /// وحدة القيمة — الرقم لوحده بيبقى بلا معنى.
  static String _unitAr(String key) => switch (key) {
        'late_penalty_percent_per_week' => '٪',
        'payment_deposit_percent' => '٪',
        'min_staff_app_build' || 'min_customer_app_build' => 'بناء',
        'contract_lead_days' ||
        'contract_replacement_days' ||
        'quote_valid_days' ||
        'payment_visit_slot_minutes' =>
          'يوم',
        'contract_warranty_months' => 'شهر',
        _ => '',
      };

  static String _preview(String key, Object? v) {
    // القيم المنطقية بتتعرض بالعربي — «false» مش نص للمدير.
    if (v is bool) return v ? 'مفعّل' : 'مقفول';
    final unit = _unitAr(key);
    if (unit.isNotEmpty && v is num) {
      return unit == '٪'
          ? '${formatNumberAr(v)}٪'
          : '${formatNumberAr(v)} $unit';
    }
    final raw = v is String ? v : '$v';
    final one = raw.replaceAll('\n', ' ').trim();
    if (one.isEmpty) return '—';
    return one.length <= 60 ? one : '${one.substring(0, 60)}…';
  }
}

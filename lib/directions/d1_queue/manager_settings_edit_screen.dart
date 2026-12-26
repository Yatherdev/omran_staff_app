// اتجاه ١ — تعديل الإعدادات: المالك بس، ومفتاح الصيانة بتأكيد صريح.
//
// الكتابة في app_config مسموحة لدور owner بس (RLS)، فالشاشة بتقول ده بدل ما
// تسيب حقول وتفشل عند الحفظ.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerSettingsEditScreen extends ConsumerStatefulWidget {
  const D1ManagerSettingsEditScreen({super.key});

  @override
  ConsumerState<D1ManagerSettingsEditScreen> createState() =>
      _D1ManagerSettingsEditScreenState();
}

class _D1ManagerSettingsEditScreenState
    extends ConsumerState<D1ManagerSettingsEditScreen> {
  /// المفاتيح اللي بتتعدّل من هنا — نفس اللي الشاشة القديمة بتعدّلها.
  static const _fields = <(String, String)>[
    ('payment_vodafone_number', 'رقم فودافون كاش'),
    ('payment_instapay_address', 'عنوان إنستاباي'),
    ('payment_support_whatsapp', 'واتساب الدعم'),
    ('payment_workshop_address_ar', 'عنوان الورشة'),
    ('payment_workshop_hours_ar', 'مواعيد الورشة'),
    ('workshop_phone', 'تليفون الورشة'),
    ('workshop_phone_2', 'تليفون الورشة ٢'),
    ('maintenance_message_ar', 'رسالة الصيانة'),
    ('min_staff_app_build', 'أقل نسخة مسموحة للموظفين'),
  ];

  final _controllers = <String, TextEditingController>{};
  bool _loaded = false;
  bool _busy = false;
  bool _maintenance = false;
  bool _maintenanceTouched = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(Map<String, dynamic> cfg) {
    if (_loaded) return;
    _loaded = true;
    for (final f in _fields) {
      final v = cfg[f.$1];
      _controllers[f.$1] = TextEditingController(
          text: v is Map ? '${v['value'] ?? ''}' : (v ?? '').toString());
    }
    _maintenance = _truthy(cfg['maintenance_mode']);
  }

  static bool _truthy(Object? v) {
    if (v is bool) return v;
    final raw = (v is Map ? v['value'] : v)?.toString().trim().toLowerCase();
    return raw == 'true' || raw == '1';
  }

  /// مفتاح الصيانة بيقفل التطبيق على الكل — تأكيد صريح قبل الحفظ.
  Future<bool> _confirmMaintenance(bool next) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(next ? 'تقفل التطبيق على الكل؟' : 'تفتح التطبيق تاني؟'),
        content: Text(
          next
              ? 'وضع الصيانة هيقفل التطبيق على كل الموظفين، ومحدش هيقدر يدخل غيرك.'
              : 'التطبيق هيرجع يشتغل لكل الموظفين.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(next ? 'أيوة، اقفل' : 'أيوة، افتح'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _save() async {
    final values = <String, String>{
      for (final f in _fields)
        if (_controllers[f.$1] != null)
          f.$1: _controllers[f.$1]!.text.trim(),
      if (_maintenanceTouched) 'maintenance_mode': '$_maintenance',
    };
    if (values.isEmpty) return;
    setState(() => _busy = true);
    try {
      await saveAppConfigValues(values);
      ref.invalidate(appConfigProvider);
      if (!mounted) return;
      staffToastOk(context, 'الإعدادات اتحفظت');
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      staffToast(context, 'فشل: ${staffErrorMessage(e)}',
          kind: StaffToastKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(staffSessionProvider).valueOrNull;
    final isOwner = session?.hasRole('owner') ?? false;

    if (!isOwner) {
      return D1Scaffold(
        appBar: const StaffAppBar(title: 'تعديل الإعدادات'),
        body: const D1Empty(
          title: 'للمالك بس',
          message: 'تعديل إعدادات التطبيق متاح لحساب المالك — كلّم المالك.',
        ),
      );
    }

    final data = ref.watch(appConfigProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'تعديل الإعدادات'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(appConfigProvider),
        ),
        data: (cfg) {
          _load(cfg);
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    const D1SectionTitle(title: 'وضع الصيانة', hint: 'بيقفل التطبيق'),
                    D1Card(
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('وضع الصيانة',
                            style: StaffText.of(context).cardBody),
                        subtitle: Text(
                          _maintenance
                              ? 'التطبيق مقفول على الموظفين'
                              : 'التطبيق شغال',
                          style: StaffText.of(context)
                              .s(12, FontWeight.w400, AppColors.staffQuietText),
                        ),
                        value: _maintenance,
                        onChanged: (v) async {
                          final ok = await _confirmMaintenance(v);
                          if (!ok) return;
                          setState(() {
                            _maintenance = v;
                            _maintenanceTouched = true;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'بيانات الدفع والورشة'),
                    for (final f in _fields) ...[
                      D1Card(
                        child: TextField(
                          controller: _controllers[f.$1],
                          minLines: 1,
                          maxLines: 3,
                          decoration: InputDecoration(labelText: f.$2),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'احفظ',
                action: 'احفظ التعديلات',
                reason: 'القيم دي اللي الموظف والعميل بيقروا',
                onPressed: _busy ? null : _save,
              ),
            ],
          );
        },
      ),
    );
  }
}

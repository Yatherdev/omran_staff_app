import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../auth/staff_session.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'manager_more_repository.dart';

// M-55 (تعديل): القيم اللي العميل بيقراها في شاشات الدفع.
// الكتابة في app_config مسموحة لدور owner بس، فأي حساب تاني بيشوف رسالة ومفيش حقول.
// ---------------------------------------------------------------------------

class ManagerSettingsEditScreen extends ConsumerStatefulWidget {
  const ManagerSettingsEditScreen({super.key});

  @override
  ConsumerState<ManagerSettingsEditScreen> createState() =>
      _ManagerSettingsEditScreenState();
}

class _ManagerSettingsEditScreenState
    extends ConsumerState<ManagerSettingsEditScreen> {
  final _vodafone = TextEditingController();
  final _instapay = TextEditingController();
  final _whatsapp = TextEditingController();
  final _address = TextEditingController();
  final _hours = TextEditingController();
  final _phone = TextEditingController();
  final _phone2 = TextEditingController();

  bool _loaded = false;
  bool _busy = false;

  @override
  void dispose() {
    _vodafone.dispose();
    _instapay.dispose();
    _whatsapp.dispose();
    _address.dispose();
    _hours.dispose();
    _phone.dispose();
    _phone2.dispose();
    super.dispose();
  }

  /// بيملا الحقول بالقيم الحالية مرة واحدة بس، وبعدها بيسيب اللي المستخدم كتبه.
  void _fillOnce(Map<String, dynamic> config) {
    if (_loaded) return;
    _loaded = true;
    _vodafone.text = _read(config, 'payment_vodafone_number');
    _instapay.text = _read(config, 'payment_instapay_address');
    _whatsapp.text = _read(config, 'payment_support_whatsapp');
    _address.text = _read(config, 'payment_workshop_address_ar');
    _hours.text = _read(config, 'payment_workshop_hours_ar');
    _phone.text = _read(config, 'workshop_phone');
    _phone2.text = _read(config, 'workshop_phone_2');
  }

  static String _read(Map<String, dynamic> config, String key) {
    final value = config[key];
    if (value == null) return '';
    final text = value.toString();
    return text.startsWith('TODO-OWNER') ? '' : text;
  }

  Future<void> _save() async {
    final values = {
      'payment_vodafone_number': _vodafone.text.trim(),
      'payment_instapay_address': _instapay.text.trim(),
      'payment_support_whatsapp': _whatsapp.text.trim(),
      'payment_workshop_address_ar': _address.text.trim(),
      'payment_workshop_hours_ar': _hours.text.trim(),
      'workshop_phone': _phone.text.trim(),
      'workshop_phone_2': _phone2.text.trim(),
    };

    if (values.values.any((v) => v.isEmpty)) {
      staffToast(
        context,
        'كل الحقول مطلوبة، من غيرها العميل مش بيلاقي رقم يحوّل عليه',
        kind: StaffToastKind.error,
      );
      return;
    }

    setState(() => _busy = true);
    try {
      await saveAppConfigValues(values);
      ref.invalidate(appConfigProvider);
      if (!mounted) return;
      staffToastOk(context, 'اتحفظت');
      Navigator.of(context).maybePop();
    } catch (e) {
      if (mounted) staffToastError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(staffSessionProvider).valueOrNull;
    final isOwner = session?.hasRole('owner') ?? false;

    if (!isOwner) {
      return StaffScaffold(
        appBar: StaffAppBar(
          title: 'تعديل بيانات الشركة',
          onClose: () => Navigator.of(context).maybePop(),
        ),
        body: const StaffBody(children: [
          StaffNote(
            text: 'التعديل ده للمالك بس. حسابك مش مالك، فمش هينفع تحفظ.',
          ),
        ]),
      );
    }

    final config = ref.watch(appConfigProvider);

    return config.when(
      loading: () => StaffScaffold(
        appBar: StaffAppBar(
          title: 'تعديل بيانات الشركة',
          onClose: () => Navigator.of(context).maybePop(),
        ),
        body: const StaffBody(
          children: [Center(child: CircularProgressIndicator())],
        ),
      ),
      error: (_, __) => StaffScaffold(
        appBar: StaffAppBar(
          title: 'تعديل بيانات الشركة',
          onClose: () => Navigator.of(context).maybePop(),
        ),
        body: StaffBody(children: [
          const StaffNote(
            text: 'مش قادرين نقرا الإعدادات. اتأكد من النت وحاول تاني.',
          ),
          const SizedBox(height: 12),
          StaffButton(
            label: 'حاول تاني',
            onPressed: () => ref.invalidate(appConfigProvider),
          ),
        ]),
      ),
      data: (c) {
        _fillOnce(c);
        return StaffScaffold(
          appBar: StaffAppBar(
            title: 'تعديل بيانات الشركة',
            subtitle: 'المالك بس',
            onClose: () => Navigator.of(context).maybePop(),
          ),
          body: StaffBody(children: [
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الدفع', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _vodafone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'رقم فودافون كاش',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _instapay,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'عنوان إنستاباي',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _whatsapp,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'واتساب الدعم',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الورشة', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _address,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'عنوان الورشة',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _hours,
                    decoration: const InputDecoration(
                      hintText: 'مواعيد الورشة',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'هاتف الورشة',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phone2,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'هاتف الورشة (٢)',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const StaffNote(
              text: 'القيم دي بتظهر للعميل في شاشة التحويل و«كاش في الورشة»، '
                  'وفي «حسابي» عند الموظف.',
            ),
            const SizedBox(height: 12),
            StaffButton(
              label: _busy ? 'بيحفظ...' : 'حفظ',
              icon: Icons.check,
              onPressed: _busy ? null : _save,
            ),
          ]),
        );
      },
    );
  }
}

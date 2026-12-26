// اتجاه ١ — المسجلين: كل عميل عمل حساب، وعدده، ورقمه، ويوم ما سجل.
//
// الشاشة دي للمدير والخبير بس (owner / management / expert). مفيش فيها أي
// تتبع نشاط: البيانات اللي بتتعرض هي اللي في profiles وقت التسجيل وخلاص —
// مفيش «آخر ظهور» ولا عدّاد دخول، ومفيش أي قراءة أو كتابة على جدول جديد.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_registrations.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1RegistrationsScreen extends ConsumerStatefulWidget {
  const D1RegistrationsScreen({super.key});

  @override
  ConsumerState<D1RegistrationsScreen> createState() =>
      _D1RegistrationsScreenState();
}

class _D1RegistrationsScreenState extends ConsumerState<D1RegistrationsScreen> {
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  /// نص البحث اللي الشاشة بتقرا بيه من السيرفر — بيتحدّث بعد ما الكتابة تهدى،
  /// مش مع كل حرف.
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final next = value.trim();
      if (next == _query) return;
      setState(() => _query = next);
    });
  }

  void _reload() => ref.invalidate(staffRegistrationsProvider);

  @override
  Widget build(BuildContext context) {
    final session = staffSessionNow(ref);
    return D1Scaffold(
      appBar: const StaffAppBar(
        title: 'المسجلين',
        subtitle: 'كل عميل عمل حساب في التطبيق',
      ),
      onRefresh: () async => _reload(),
      body: staffCanSeeRegistrations(session)
          ? _body()
          : const D1NoPermission(what: 'قايمة المسجلين'),
    );
  }

  Widget _body() {
    final data = ref.watch(staffRegistrationsProvider(_query));
    return data.when(
      loading: () => const D1Loading(),
      error: (e, _) => D1Error(
        message: staffErrorMessage(e),
        detail: staffErrorDetail(e),
        onRetry: _reload,
      ),
      data: (result) => ListView(
        padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 16),
        children: [
          _RegistrationsTotalCard(
            total: result.total,
            matched: result.matched,
            searching: _query.isNotEmpty,
          ),
          const SizedBox(height: D1.gap),
          StaffFilterBar(
            controller: _search,
            hint: 'ابحث بالاسم أو الموبايل',
            onChanged: _onSearch,
          ),
          const SizedBox(height: D1.gap),
          if (result.rows.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: _query.isEmpty
                  ? const D1Empty(
                      title: 'مفيش مسجلين لسه',
                      message: 'أول ما حد يعمل حساب في التطبيق هيظهر هنا.',
                    )
                  : const D1Empty(
                      title: 'مفيش نتايج',
                      message: 'جرّب اسم تاني، أو رقم موبايل مختلف.',
                    ),
            )
          else ...[
            D1SectionTitle(
              title: _query.isEmpty ? 'كل المسجلين' : 'نتايج البحث',
              hint: _query.isEmpty
                  ? 'الأحدث تسجيلًا الأول'
                  : '${formatNumberAr(result.matched)} نتيجة',
            ),
            for (final customer in result.rows) ...[
              _RegistrationRow(customer: customer),
              const SizedBox(height: 8),
            ],
            if (result.truncated)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'بيظهر أول ${formatNumberAr(result.rows.length)} من '
                  '${formatNumberAr(result.matched)} — استخدم البحث للوصول '
                  'لباقي المسجلين.',
                  style: StaffText.of(context)
                      .s(11.5, FontWeight.w400, AppColors.staffQuietText),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// العدد اللي الشاشة كلها مبنية عليه: إجمالي المسجلين في التطبيق.
/// وقت البحث بيضيف سطر صغير بعدد النتايج، عشان الرقم الكبير يفضل هو الإجمالي
/// الحقيقي وميتلخبطش مع عدد نتايج البحث.
class _RegistrationsTotalCard extends StatelessWidget {
  const _RegistrationsTotalCard({
    required this.total,
    required this.matched,
    required this.searching,
  });

  final int total;
  final int matched;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return D1Card(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('إجمالي المسجلين',
              style: t.s(11.5, FontWeight.w400, AppColors.staffLabel)),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(formatNumberAr(total),
                  style: t.s(32, FontWeight.w700, AppColors.heading)),
              const SizedBox(width: 6),
              Text('عميل',
                  style: t.s(12, FontWeight.w400, AppColors.staffQuietText)),
            ],
          ),
          if (searching) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.staffQuiet,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'البحث رجّع ${formatNumberAr(matched)} من ${formatNumberAr(total)}',
                style: t.s(11, FontWeight.w600, AppColors.staffLabel),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// صف مسجّل واحد: الاسم، والموبايل بالأرقام زي ما اتسجل، ويوم التسجيل.
class _RegistrationRow extends StatelessWidget {
  const _RegistrationRow({required this.customer});

  final StaffRegisteredCustomer customer;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final name = customer.name.trim();
    final phone = customer.phone.trim();
    return D1Card(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name.isEmpty ? 'بدون اسم' : name,
                  style: t.s(13.5, FontWeight.w700, AppColors.heading),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      size: 13,
                      color: AppColors.staffPlaceholderIcon,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: StaffLtrText(
                        phone.isEmpty ? 'مفيش رقم' : phone,
                        style: t.s(12, FontWeight.w400, AppColors.staffQuietText),
                        align: TextAlign.start,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('مسجل في',
                  style: t.s(10, FontWeight.w400, AppColors.staffQuietText)),
              const SizedBox(height: 2),
              Text(
                formatDateArOr(customer.createdAt?.toIso8601String()),
                style: t.s(11.5, FontWeight.w600, AppColors.staffLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

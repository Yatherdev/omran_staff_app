// مكوّنات اتجاه «الطابور» — كلها بسيطة ومقروءة، وكل واحدة بتعمل حاجة واحدة.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/widgets/app_image.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_photo_gallery.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_order_screen.dart';
import 'd1_tokens.dart';

/// كارت أبيض بحد رفيع — نفس شكل كارت الرئيسية.
class D1Card extends StatelessWidget {
  const D1Card({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    // ملاحظة: على التابلت البادينج بيتكبر لوحده في build لو مفيش padding
    // مخصوص — الكارت الصغير على شاشة كبيرة بيبان مزنوق.
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final wide = Sizes.of(context).isWide;
    final card = Container(
      // على التابلت الكارت زجاج: لمعة خفيفة من فوق، شفافية بسيطة على أرضية
      // الكريم، حد أبيض ناعم وظل واطي — بدل الأبيض المسطّح بحد رفيع.
      // على الموبايل بيفضل زي ما هو بالحرف.
      decoration: wide
          ? BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [
                  Colors.white.withValues(alpha: 0.96),
                  Colors.white.withValues(alpha: 0.80),
                ],
                stops: const [0.0, 1.0],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.07),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.75),
                  blurRadius: 2,
                  offset: const Offset(0, -1),
                ),
              ],
            )
          : BoxDecoration(
              color: AppColors.staffCard,
              border: Border.all(color: AppColors.staffBorder),
              borderRadius: BorderRadius.circular(D1.radius),
            ),
      padding: wide ? const EdgeInsets.all(22) : padding,
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(wide ? 18 : D1.radius),
      child: card,
    );
  }
}

/// سطر بيانات: ليبل رمادي صغير على الشمال، القيمة على اليمين.
class D1Row extends StatelessWidget {
  const D1Row({
    super.key,
    required this.label,
    required this.value,
    this.strong = false,
    this.ltr = false,
    this.dense = false,
    this.trailing,
  });

  final String label;
  final String value;
  final bool strong;
  final bool ltr;

  /// صف مضغوط — للكروت اللي فيها صفوف كتير.
  final bool dense;

  /// ويدجت بيتحط بعد القيمة (زي زرار اتصال). null = مفيش.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 3 : 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // المفتاح يمين والقيمة في آخر السطر الشمال — جدول بيتقرا على طول.
          Text(label, style: t.cardKey),
          const SizedBox(width: 12),
          Expanded(
            // مفيش trailing: نفس الشكل القديم بالحرف (الاختبارات الذهبية
            // بتقارن البكسل، فأي صف من غير زرار لازم يفضل زي ما هو).
            child: trailing == null
                ? Text(
                    value.isEmpty ? '—' : value,
                    style: strong ? t.cardValueBold : t.cardValue,
                    textDirection: ltr ? TextDirection.ltr : null,
                    textAlign: TextAlign.end,
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          value.isEmpty ? '—' : value,
                          style: strong ? t.cardValueBold : t.cardValue,
                          textDirection: ltr ? TextDirection.ltr : null,
                          textAlign: TextAlign.end,
                        ),
                      ),
                      const SizedBox(width: 6),
                      trailing!,
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// سطر «الخطوة الجاية» — الشريط اللي بيفضل ثابت تحت كل شاشة في الاتجاه.
class D1NextAction extends StatelessWidget {
  const D1NextAction({
    super.key,
    required this.action,
    required this.reason,
    this.money = '',
    this.onPressed,
    this.secondary,
    this.cta = 'نفّذ',
  });

  final String action;
  final String reason;

  /// مبلغ الشريط — سطر لوحده، أرقام كاملة، مفيش قص.
  final String money;
  final VoidCallback? onPressed;
  final Widget? secondary;

  /// نص الزرار. «نفّذ» مش واضحة في كل السياقات، فكل شاشة بتقول فعلها.
  final String cta;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final bar = Container(
      decoration: const BoxDecoration(
        color: AppColors.staffCard,
        border: Border(top: BorderSide(color: AppColors.staffBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(D1.gutter, 10, D1.gutter, 12),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('الخطوة الجاية', style: t.s(11, FontWeight.w400, AppColors.staffLabel)),
                  const SizedBox(height: 2),
                  Text(action,
                      style: t.s(14, FontWeight.w700, AppColors.heading),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text(reason,
                      style: t.s(11, FontWeight.w400, AppColors.staffQuietText),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  if (money.isNotEmpty)
                    Text(money,
                        style: t.s(12, FontWeight.w700, AppColors.heading),
                        softWrap: true),
                ],
              ),
            ),
            if (secondary != null) ...[secondary!, const SizedBox(width: 8)],
            // عرض ثابت ١٠٨ كان بيقصّ الأفعال الطويلة («سجّل المر...») —
            // الحد الأدنى ١٠٨ والزرار ياخد عرض نصّه.
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 108),
              child: StaffButton(
                label: cta,
                onPressed: onPressed,
                expand: false,
              ),
            ),
          ],
        ),
      ),
    );
    if (!Sizes.of(context).isWide) return bar;
    // على التابلت المحتوى بيكمّل تحت الشريط، فبنعمل تلاشي بسيط فوقه بدل
    // ما آخر صف يتقصّ بنصّه على حرف الشاشة.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 22,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                AppColors.page,
                AppColors.page.withValues(alpha: 0),
              ],
            ),
          ),
        ),
        bar,
      ],
    );
  }
}

/// مسار الطلب: ٥ خطوات، الحالية واضحة واللي بعدها رمادية.
class D1StepRail extends StatelessWidget {
  const D1StepRail({super.key, required this.steps});

  final List<D1Step> steps;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < steps.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: switch (steps[i].state) {
                D1StepState.done => AppColors.staffQuiet,
                D1StepState.current => AppColors.primary,
                D1StepState.next => AppColors.staffCard,
              },
              border: Border.all(color: AppColors.staffBorder),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${formatNumberAr(i + 1)} · ${steps[i].label}',
              style: t.s(
                11.5,
                steps[i].state == D1StepState.current
                    ? FontWeight.w700
                    : FontWeight.w400,
                steps[i].state == D1StepState.current
                    ? AppColors.staffOnAccent
                    : AppColors.staffLabel,
              ),
            ),
          ),
      ],
    );
  }
}

/// شريط أرقام صغير: ليبل + قيمة، بيتكرر في كل شاشة.
class D1Stat extends StatelessWidget {
  const D1Stat({
    super.key,
    required this.label,
    required this.value,
    this.tone = D1StatTone.neutral,
  });

  final String label;
  final String value;
  final D1StatTone tone;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final color = switch (tone) {
      D1StatTone.good => AppColors.staffOkText,
      D1StatTone.bad => AppColors.staffBadText,
      D1StatTone.neutral => AppColors.heading,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(D1.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: t.s(11, FontWeight.w400, AppColors.staffLabel)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: t.s(17, FontWeight.w700, color)),
          ),
        ],
      ),
    );
  }
}

enum D1StatTone { neutral, good, bad }

/// عنوان قسم في الاتجاه: رقم الخطوة + اسم القسم + اللي المفروض يحصل.
class D1SectionTitle extends StatelessWidget {
  const D1SectionTitle({
    super.key,
    required this.title,
    this.hint,
  });

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Text(title, style: t.s(16, FontWeight.w700, AppColors.heading)),
          if (hint != null) ...[
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                hint!,
                style: t.s(12, FontWeight.w400, AppColors.staffQuietText),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// صف إداري: رقم/اسم + عميل + حالة + مبلغ — نفس اللي في جدول الرئيسية،
/// بس ككارت بيتقرا على التابلت والموبايل.
class D1RowCard extends StatelessWidget {
  const D1RowCard({
    super.key,
    required this.title,
    this.subtitle = '',
    this.money = '',
    this.status = '',
    this.amount = '',
    this.flag = '',
    this.onTap,
  });

  final String title;
  final String subtitle;

  /// مبلغ مربوط بجملة (زي «متبقي ٥٠,٤٠٠ ج.م» أو «مدفوع … من …»).
  /// ليه سطر لوحده وما بيتقصّش: السطر الوصفي هو اللي بيتقص، مش الفلوس.
  final String money;
  final String status;
  final String amount;
  final String flag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return D1Card(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title.isEmpty ? '—' : title,
                        style: t.s(13.5, FontWeight.w700, AppColors.heading),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (flag.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.errorTint,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(flag, style: t.s(10.5, FontWeight.w700, AppColors.staffBadText)),
                      ),
                    ],
                  ],
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  // سطرين مسموحين: التفاصيل ماتتقصّش بنقط أبدًا.
                  Text(subtitle,
                      style: t.s(12, FontWeight.w400, AppColors.staffQuietText),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
                if (money.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  // الفلوس سطر لوحدها وبأرقام كاملة — مفيش maxLines ولا قص.
                  Text(money,
                      style: t.s(12, FontWeight.w700, AppColors.heading),
                      softWrap: true),
                ],
              ],
            ),
          ),
          if (status.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(status, style: t.s(11.5, FontWeight.w600, AppColors.staffLabel)),
          ],
          if (amount.isNotEmpty) ...[
            const SizedBox(width: 10),
            // الفلوس في كارت السطر: بتصغر بدل ما تتقطع.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child:
                    Text(amount, style: t.s(13, FontWeight.w700, AppColors.heading)),
              ),
            ),
          ],
          const SizedBox(width: 4),
          const Icon(Icons.chevron_left, size: 16, color: Color(0xFF8A7C6F)),
        ],
      ),
    );
  }
}

/// زرار بينفّذ إجراء حقيقي: بيمنع الدوس مرتين، وبيوري إنه شغال،
/// وبيرجّع رسالة واضحة لو الإجراء فشل.
class D1RunButton extends StatefulWidget {
  const D1RunButton({
    super.key,
    required this.label,
    required this.run,
    this.done = 'تم',
    this.filled = true,
    this.enabled = true,
  });

  final String label;
  final Future<void> Function() run;
  final String done;
  final bool filled;

  /// لو false: الزرار مقفول ومش بيتداس — غير `filled` اللي للشكل بس.
  final bool enabled;

  @override
  State<D1RunButton> createState() => _D1RunButtonState();
}

class _D1RunButtonState extends State<D1RunButton> {
  bool _busy = false;

  Future<void> _press() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.run();
      if (mounted) staffToast(context, widget.done, kind: StaffToastKind.ok);
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = _busy
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(widget.label);
    final onPressed = (_busy || !widget.enabled) ? null : _press;
    return widget.filled
        ? FilledButton(
            onPressed: onPressed,
            child: child,
          )
        : OutlinedButton(
            onPressed: onPressed,
            child: child,
          );
  }
}

/// صفحة الاتجاه: نفس الـscaffold بتاع التطبيق، بس المحتوى بيتوسّط
/// وبعرض أقصى ٧٢٠ على التابلت — عشان الكروت ماتتمططش على الشاشة كلها.
class D1Scaffold extends StatelessWidget {
  const D1Scaffold({
    super.key,
    this.appBar,
    required this.body,
    this.bottomNavigationBar,
    this.onRefresh,
    this.maxContent = defaultMaxContent,
  });

  final StaffAppBar? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;

  /// السحب لتحت لتحديث الشاشة. نفس ألوان التطبيق ونفس سلوك StaffBody:
  /// المحتوى القديم بيفضل ظاهر لحد ما الجديد يوصل.
  final Future<void> Function()? onRefresh;

  /// أقصى عرض للمحتوى على التابلت. الشاشات اللي بعمودين (زي الطلب) بتوسّعه.
  static const double defaultMaxContent = 720;

  final double maxContent;

  @override
  Widget build(BuildContext context) {
    final refresh = onRefresh;
    return StaffScaffold(
      appBar: appBar,
      body: LayoutBuilder(
        builder: (context, box) {
          Widget content = body;
          if (refresh != null) {
            content = RefreshIndicator(
              onRefresh: refresh,
              color: AppColors.primary,
              backgroundColor: AppColors.staffCard,
              child: content,
            );
          }
          if (box.maxWidth <= 600) return content;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContent),
              child: content,
            ),
          );
        },
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}


/// شريط صور: مربعات متساوية بعدد الصور الحقيقي (من photo_paths).
/// مفيش صور = مفيش شريط خالص، عشان الكارت يقصر وميسيبش فراغ.
class D1PhotoStrip extends ConsumerWidget {
  const D1PhotoStrip({
    super.key,
    required this.paths,
    this.bucket = 'request-media',
    this.max = 5,
    this.onTap,
  });

  final List<String> paths;
  final String bucket;
  final int max;
  final void Function(int index)? onTap;

  /// مقاس ثابت للصورة الواحدة — صورة واحدة مش بتاخد الشاشة.
  static const double _tile = 92;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (paths.isEmpty) return const SizedBox.shrink();
    final shown = paths.take(max).toList();
    final extra = paths.length - shown.length;
    // الكارت بيلفّ حوالين الصور: صورة واحدة = مربع واحد بس.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.staffCard,
          borderRadius: BorderRadius.circular(D1.radius),
          border: Border.all(color: AppColors.staffBorder),
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < shown.length; i++)
              _D1PhotoTile(
                bucket: bucket,
                path: shown[i],
                size: _tile,
                onTap: onTap == null ? null : () => onTap!(i),
              ),
            if (extra > 0)
              Container(
                width: _tile,
                height: _tile,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.staffQuiet,
                  borderRadius: BorderRadius.circular(D1.radius),
                ),
                child: Text('+${formatNumberAr(extra)}',
                    style: StaffText.of(context)
                        .s(13, FontWeight.w700, AppColors.staffQuietText)),
              ),
          ],
        ),
      ),
    );
  }
}

/// صورة واحدة من الستوريج: بتجيب Signed URL حقيقي وبتعرضها.
/// وهي بتتحمّل أو لو مفيش شبكة بتفضل مربع هادي — مش أيقونة «صورة مكسورة».
class _D1PhotoTile extends ConsumerWidget {
  const _D1PhotoTile({
    required this.bucket,
    required this.path,
    required this.size,
    this.onTap,
  });

  final String bucket;
  final String path;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(staffSignedUrlProvider(staffPhotoKey(bucket, path)));
    return SizedBox(
      width: size,
      height: size,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(D1.radius),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(D1.radius),
          child: Container(
            color: AppColors.staffQuiet,
            child: url.when(
              data: (u) => AppImage(url: u, memCacheWidth: 320),
              loading: () => const Center(
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (_, __) => Center(
                child: Icon(Icons.image_outlined,
                    size: 20, color: AppColors.staffPlaceholderIcon),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// المرحلة الحالية للطلب: آخر مرحلة اتسجلت في order_stages باسمها العربي.
/// المرحلة مش عمود على الطلب — هي صفوف في order_stages.
String d1CurrentStageAr(Map<dynamic, dynamic> m) {
  final names = (m['stage_names'] as Map?) ?? const {};
  final stages = (m['stages'] as List?) ?? const [];
  if (stages.isEmpty) return '';
  final last = stages.last;
  final key = last is Map ? '${last['stage_key'] ?? ''}' : '';
  final name = names[key];
  return name == null ? '' : '$name';
}

/// فتح شاشة الطلب من أي صف. لو الصف مش مربوط بطلب بنقول للموظف السبب
/// بالكلام بدل ما نفتح شاشة فاضية.
void d1OpenOrder(BuildContext context, String orderId) {
  if (orderId.trim().isEmpty) {
    staffToast(context, 'الصف ده مش مربوط بطلب — مفيش حاجة تفتح',
        kind: StaffToastKind.error);
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => D1OrderScreen(orderId: orderId)),
  );
}

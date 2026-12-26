// اتجاه ١ — مُسعّر الطلب: أنهي وحدة لسه من غير سعر، وإيه اللي محتاج يتظبط.
//
// القرار هنا واحد: «أكمّل تسعير أنهي وحدة، وكمّل العرض إمتى؟»
// فالشاشة بتعرض الوحدات اللي عليها سعر واللي من غير، ومجموع الطلب،
// والإجراء الوحيد اللي مطلوب.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_quote_editor.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1QuoteBuilderScreen extends ConsumerStatefulWidget {
  const D1QuoteBuilderScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<D1QuoteBuilderScreen> createState() => _D1QuoteBuilderScreenState();
}

class _D1QuoteBuilderScreenState extends ConsumerState<D1QuoteBuilderScreen> {

  /// بيفتح محرر العرض (البناء والتسعير والإرسال) ويرجّع يحدّث الشاشة.
  Future<void> _openEditor({String? quoteId}) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => EmployeeQuoteBuilderScreen(
        orderId: widget.orderId,
        quoteId: quoteId,
      ),
    ));
    if (!mounted) return;
    ref.invalidate(quoteBuilderProvider(widget.orderId));
  }

  bool _sending = false;

  /// إرسال المسودة للعميل — نفس مسار التطبيق (`staff_send_quote`).
  Future<void> _sendDraft(String versionId) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await staffSendQuote(versionId);
      ref.invalidate(quoteBuilderProvider(widget.orderId));
      if (mounted) staffToast(context, 'العرض اتبعت للعميل', kind: StaffToastKind.ok);
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderId = widget.orderId;
    final builder = ref.watch(quoteBuilderProvider(orderId));
    final units = ref.watch(employeeOrderUnitsProvider(orderId));

    return D1Scaffold(
      appBar: const StaffAppBar(
        title: 'تسعير الطلب',
        subtitle: 'كل وحدة و سعرها',
      ),
      body: builder.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(quoteBuilderProvider(orderId)),
        ),
        data: (data) {
          final quotes = data.quotes;
          final total = quotes.fold<double>(0, (s, q) => s + q.total);
          final drafts = quotes.where((q) => q.isDraft).length;
          // المسودات اللي ليها نسخة محفوظة — هي بس اللي ينفع تتبعت.
          final sendable = quotes
              .where((q) => q.isDraft && (q.versionId ?? '').isNotEmpty)
              .toList();
          // مسودة «جاهزة للإرسال» = ليها نسخة محفوظة ومسعّرة.
          // رقم العرض مش شرط هنا: الداتابيز هي اللي بتصدره وقت الإرسال
          // (staff_send_quote)، والشرط عليه كان بيقفل الزرار للأبد.
          final ready = sendable.where((q) => q.total > 0).toList();
          final blockedReason = ready.isEmpty
              ? (sendable.isEmpty
                  ? 'مفيش مسودة محفوظة للإرسال'
                  : 'المسودة ناقصة — سعّر البنود الأول')
              : (ready.length > 1
                  ? '${formatNumberAr(ready.length)} مسودات جاهزة — اختار واحدة من فوق'
                  : '');
          final unitCount = units.valueOrNull?.units.length ?? 0;
          final pricedRooms = quotes.where((q) => q.total > 0).length;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data.customerName.isEmpty ? 'عميل' : data.customerName,
                            style: StaffText.of(context)
                                .s(15, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'طلب ${data.orderNumber.isEmpty ? '—' : data.orderNumber}',
                            style: StaffText.of(context)
                                .s(12, FontWeight.w400, AppColors.muted),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              D1Stat(label: 'المجموع', value: formatEgpAr(total)),
                              const SizedBox(width: 18),
                              D1Stat(label: 'وحدات مسعّرة', value: formatNumberAr(pricedRooms)),
                              const SizedBox(width: 18),
                              D1Stat(label: 'مسودات', value: formatNumberAr(drafts)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'الوحدات', hint: 'كل وحدة و سعرها'),
                    if (quotes.isEmpty && unitCount == 0)
                      const D1Empty(
                        title: 'مفيش وحدات',
                        message: 'ضيف وحدة للطلب الأول عشان تسعّرها.',
                      )
                    else ...[
                      for (final q in quotes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: D1RowCard(
                            title: q.roomName.isEmpty ? 'وحدة' : q.roomName,
                            subtitle: q.offerNumber.isEmpty
                                ? 'من غير رقم عرض'
                                : 'عرض ${q.offerNumber}',
                            status: q.statusAr,
                            amount: q.total > 0 ? formatEgpAr(q.total) : '—',
                            // الصف بيفتح المحرر الحقيقي: بنود وسعر ورقم عرض
                            // وإرسال للعميل — مفيش توست مكان شاشة.
                            onTap: () => _openEditor(quoteId: q.quoteId),
                          ),
                        ),
                      if (quotes.length < unitCount)
                        for (final name in data.rooms
                            .where((r) => !quotes.any((q) => q.roomName == r.name))
                            .map((r) => r.name))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: D1RowCard(
                              title: name.isEmpty ? 'وحدة' : name,
                              subtitle: 'من غير عرض سعر لسه',
                              status: 'محتاج تسعير',
                              amount: '—',
                              onTap: () => _openEditor(),
                            ),
                          ),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                action: ready.length == 1 ? 'ابعت العرض للعميل' : blockedReason,
                reason: ready.length == 1
                    ? 'المسودة مسعّرة وفيها رقم عرض والعميل مستني'
                    : 'الإرسال لمسودة محفوظة ومسعّرة',
                cta: _sending ? 'بيبعت…' : 'ابعت',
                onPressed: ready.length == 1 && !_sending
                    ? () => _sendDraft(ready.first.versionId!)
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

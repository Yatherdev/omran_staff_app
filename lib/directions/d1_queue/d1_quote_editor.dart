import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_clock.dart';
import '../../data/auth_repository.dart';
import '../../core/formatters.dart';
import '../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/staff_async.dart';
import '../../presentation/staff/staff_permissions_banner.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_data_display.dart';
import '../../presentation/staff/staff_feedback.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/employee/employee_quote_document_screen.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_journey_v2.dart';
import '../../presentation/staff/staff_realtime.dart';
import '../../presentation/staff/staff_photo_gallery.dart';
import '../../presentation/staff/staff_toast.dart';
import '../../presentation/widgets/app_image.dart';
import 'd1_tokens.dart';

part 'd1_quote_editor_body.dart';
part 'd1_quote_editor_cards.dart';
part 'd1_quote_rail.dart';

// ---------------------------------------------------------------------------
// E-10 عرض السعر — the employee's quote builder.
//
// Rules this screen obeys, all enforced again in the database:
//   * One quote = one unit/room. A full-furnishing order gets several quotes.
//   * Every بند has its own pricing method, chosen by the employee: per linear
//     metre (qty × price × storeys), per square metre, per unit, a flat amount,
//     or any method he types.
//   * Nothing is priced, split or defaulted automatically.
//   * A sent quote is a document: editing it opens a NEW version with its own
//     number, and the old one stays in the سجل.
//
// MONEY: always `formatEgpAr` (it appends «ج.م» once). Never `staffMoneyAr`
// from staff_labels.dart — it appends «ج.م» a second time and prints
// «٦٥٬٤٠٠ ج.م ج.م».
// ---------------------------------------------------------------------------

// --- data ----------------------------------------------------------------

// --- digits --------------------------------------------------------------

/// الحقول الرقمية بتعرض الأرقام عربية-هندية زي باقي الشاشة، والموظف بيكتب من
/// كيبورد لاتيني عادي — التحويل بيحصل وهو بيكتب.
class ArabicDigitsFormatter extends TextInputFormatter {
  const ArabicDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = toArabicDigits(newValue.text).replaceAll('.', '٫');
    if (text == newValue.text) return newValue;
    return newValue.copyWith(text: text);
  }
}

/// رقم من حقل مكتوب عربي-هندي (أو لاتيني) — null لو مش رقم.
double? parseArNum(String raw) {
  var s = raw.trim().replaceAll('٫', '.').replaceAll('٬', '');
  s = s.replaceAll(',', '');
  if (s.isEmpty) return null;
  final latin = String.fromCharCodes(s.codeUnits.map(
    (c) => (c >= 0x0660 && c <= 0x0669) ? c - 0x0660 + 0x30 : c,
  ));
  return double.tryParse(latin);
}

/// نفس الشيء لعدد صحيح (أدوار، أيام، شهور، نسبة).
int? parseIntAr(String raw) {
  final v = parseArNum(raw);
  return v == null ? null : v.round();
}

// --- the screen ----------------------------------------------------------

/// العرض اللي بيتفتح من بره المحرر: عرض واحد للطلب → هو، وأكتر من عرض →
/// قايمة العروض عشان الموظف يختار الوحدة. مفيش عروض → شاشة عرض جديد.
String? quoteToOpen(List<QuoteSummary> quotes) =>
    quotes.length == 1 ? quotes.first.quoteId : null;

/// يفتح العرض الساري للطلب من أي شاشة تانية (تفاصيل الطلب، شريط الوحدة).
Future<void> openOrderCurrentQuote(
  BuildContext context,
  WidgetRef ref,
  String orderId,
) async {
  var data = ref.read(quoteBuilderProvider(orderId)).valueOrNull;
  if (data == null) {
    try {
      data = await ref.read(quoteBuilderProvider(orderId).future);
    } catch (error) {
      // فشل القراءة مش معناها «مفيش عرض»: لو فتحنا شاشة عرض جديد هنا،
      // ممكن يتعمل عرض تاني لنفس الطلب. بنقول للموظف ونقف.
      if (context.mounted) staffToastError(context, error);
      return;
    }
  }
  if (!context.mounted) return;
  final quoteId = quoteToOpen(data?.quotes ?? const <QuoteSummary>[]);
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => EmployeeQuoteBuilderScreen(
      orderId: orderId,
      quoteId: quoteId,
    ),
  ));
}

class EmployeeQuoteBuilderScreen extends ConsumerWidget {
  const EmployeeQuoteBuilderScreen({
    super.key,
    required this.orderId,
    this.quoteId,
  });

  final String orderId;

  /// Null = choose a room first. Set = edit that quote.
  final String? quoteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (quoteId == null) {
      return _RoomPicker(orderId: orderId);
    }
    return _QuoteEditor(orderId: orderId, quoteId: quoteId!);
  }
}

// --- step 1: which room? --------------------------------------------------

class _RoomPicker extends ConsumerWidget {
  const _RoomPicker({required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(quoteBuilderProvider(orderId));
    return StaffAsyncScaffold<QuoteBuilderData>(
      value: async,
      title: 'عرض سعر',
      loadingRows: 5,
      onClose: staffClose(context),
      onRetry: () => ref.invalidate(quoteBuilderProvider(orderId)),
      subtitleOf: (d) => d.customerName.isEmpty
          ? d.orderNumber
          : '${d.orderNumber} · ${d.customerName}',
      onRefresh: () async => ref.invalidate(quoteBuilderProvider(orderId)),
      children: (d) => [
        const StaffNote(
          text: 'كل عرض لوحدة واحدة. الفرش الكامل = عرض لكل أوضة برقمه.',
        ),
        if (d.quotes.isNotEmpty) ...[
          const SizedBox(height: 16),
          StaffSectionHeader(
            title: 'عروض الطلب',
            qualifier: '${formatNumberAr(d.quotes.length)} عرض',
          ),
          const SizedBox(height: 8),
          StaffTable(
            columns: const [
              StaffTableColumn(header: 'العرض', flex: 2),
              StaffTableColumn(header: 'الوحدة', flex: 2),
              StaffTableColumn(header: 'الحالة', flex: 2),
              StaffTableColumn(header: 'الإجمالي', flex: 2),
            ],
            rows: [
              for (final q in d.quotes)
                [
                  StaffLtrText(
                    q.offerNumber.isEmpty ? 'مسودة' : q.offerNumber,
                    style: StaffText.of(context).tableBody,
                    align: TextAlign.right,
                  ),
                  Text(
                    q.roomName.isEmpty ? '—' : q.roomName,
                    style: StaffText.of(context).tableBody,
                  ),
                  Text(q.statusAr, style: StaffText.of(context).tableBody),
                  StaffLtrText(
                    formatEgpAr(q.total),
                    style: StaffText.of(context).tableAmount,
                  ),
                ],
            ],
            onRowTap: (i) => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => EmployeeQuoteBuilderScreen(
                orderId: orderId,
                quoteId: d.quotes[i].quoteId,
              ),
            )),
          ),
        ],
        const SizedBox(height: 16),
        const StaffSectionHeader(title: 'افتح عرض جديد لوحدة'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in d.rooms)
              StaffChip(
                label: r.name,
                selected: false,
                onTap: () => _createQuote(context, ref, r),
              ),
            StaffChip(
              label: '+ وحدة تانية',
              selected: false,
              onTap: () => _createQuote(context, ref, null),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Future<void> _createQuote(
    BuildContext context,
    WidgetRef ref,
    QuoteRoomOption? room,
  ) async {
    var name = room?.name ?? '';
    if (room == null) {
      final typed = await _askText(
        context,
        title: 'اسم الوحدة',
        hint: 'مثال: المطبخ',
      );
      if (typed == null || typed.trim().isEmpty) return;
      name = typed.trim();
    }
    try {
      final id = await staffCreateQuote(
        requestId: orderId,
        roomName: name,
        requestRoomId: room?.requestRoomId,
      );
      if (!context.mounted) return;
      ref.invalidate(quoteBuilderProvider(orderId));
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => EmployeeQuoteBuilderScreen(
          orderId: orderId,
          quoteId: id,
        ),
      ));
    } catch (e) {
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }
}

// --- step 2: the quote itself -------------------------------------------

class _ItemDraft {
  _ItemDraft({QuoteDraftItem? from})
      : title = TextEditingController(text: from?.title ?? ''),
        method = TextEditingController(text: from?.pricingMethod ?? ''),
        qty = TextEditingController(
            text: toArabicDigits(from == null ? '1' : _trim(from.qty))),
        unit = TextEditingController(text: from?.unit ?? ''),
        price = TextEditingController(
            text: from == null ? '' : toArabicDigits(_trim(from.unitPrice))),
        storeys = TextEditingController(
            text: toArabicDigits(from == null ? '1' : '${from.storeys}')),
        basis = TextEditingController(text: from?.basisLine ?? ''),
        basisEdited = (from?.basisLine ?? '').isNotEmpty;

  final TextEditingController title;
  final TextEditingController method;
  final TextEditingController qty;
  final TextEditingController unit;
  final TextEditingController price;
  final TextEditingController storeys;
  final TextEditingController basis;

  /// Once the employee writes the basis line himself, we stop overwriting it.
  bool basisEdited;

  static String _trim(double v) =>
      v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  double get qtyValue => parseArNum(qty.text) ?? 1;
  double get priceValue => parseArNum(price.text) ?? 0;
  int get storeysValue {
    final v = parseIntAr(storeys.text) ?? 1;
    return v < 1 ? 1 : v;
  }

  double get lineTotal => qtyValue * priceValue * storeysValue;

  /// The human line the customer reads under the item name. Built from the
  /// method the employee chose; he can always rewrite it.
  String composeBasis() {
    final m = method.text.trim();
    final q = formatNumberAr(qtyValue);
    final p = formatEgpAr(priceValue);
    final s = formatNumberAr(storeysValue);
    switch (m) {
      case 'بالمتر الطولي':
        return storeysValue > 1
            ? '$q متر طولي × $p للمتر الطولي × $s دور'
            : '$q متر طولي × $p للمتر الطولي';
      case 'بالمتر المسطح':
        return '$q متر مربع × $p للمتر المربع';
      case 'بالوحدة':
        return '$q وحدات × $p للوحدة';
      case 'بالمقاس':
        return '$q بالمقاس × $p';
      case 'مبلغ مباشر':
        return 'سعر مباشر';
      default:
        if (m.isEmpty) return '';
        return '$q × $p · $m';
    }
  }

  void dispose() {
    title.dispose();
    method.dispose();
    qty.dispose();
    unit.dispose();
    price.dispose();
    storeys.dispose();
    basis.dispose();
  }
}

class _MatDraft {
  _MatDraft({QuoteDraftMaterial? from})
      : name = TextEditingController(text: from?.name ?? ''),
        code = TextEditingController(text: from?.code ?? ''),
        kind = TextEditingController(text: from?.kind ?? '');

  final TextEditingController name;
  final TextEditingController code;
  final TextEditingController kind;

  void dispose() {
    name.dispose();
    code.dispose();
    kind.dispose();
  }
}

const _kMethods = [
  'بالمتر الطولي',
  'بالمتر المسطح',
  'بالوحدة',
  'بالمقاس',
  'مبلغ مباشر',
];
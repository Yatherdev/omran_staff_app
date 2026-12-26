// اتجاه ١ — المصنّعين.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/resources/resources_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'resources_manufacturer_screen.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ResourcesManufacturersScreen extends ConsumerWidget {
  const D1ResourcesManufacturersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(resourcesCatalogProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المصنّعين', subtitle: 'المصانع والموردين'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(resourcesCatalogProvider),
        ),
        data: (raw) {
          final rows = _rows(raw);
          if (rows.isEmpty) {
            return const D1Empty(
              title: 'الكتالوج فاضي',
              message: 'ضيف أول عنصر عشان الموظف يقدر يسعّر.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Stat(label: 'العدد', value: formatNumberAr(rows.length)),
              const SizedBox(height: D1.gap),
              for (final r in rows.take(40)) ...[
                D1RowCard(
                  title: (r['name_ar'] ?? r['name'] ?? r['code'] ?? r['id'] ?? '—').toString(),
                  subtitle: (r['kind'] ?? r['manufacturer_name'] ?? r['factory_name'] ?? '').toString(),
                  status: (r['thickness_mm'] ?? '').toString(),
                  amount: _price(r),
                  // صف المصنّع بيفتح شاشة المصنّع نفسه.
                  onTap: () {
                    final id = (r['id'] ?? '').toString();
                    if (id.isEmpty) return;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            D1ResourcesManufacturerScreen(manufacturerId: id),
                      ),
                    );
                  },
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
    if (raw is Map) {
      final list = raw['manufacturers'];
      if (list is List) {
        return [
          for (final r in list)
            if (r is Map) r.cast<String, dynamic>(),
        ];
      }
    }
    if (raw is List) {
      return [
        for (final r in raw)
          if (r is Map) r.cast<String, dynamic>(),
      ];
    }
    return const [];
  }

  static String _price(Map<String, dynamic> r) {
    final v = r['board_price'] ?? r['price'] ?? r['price_unit'];
    if (v is num && v > 0) return formatEgpAr(v);
    if (v is String && v.isNotEmpty) return v;
    return '—';
  }
}

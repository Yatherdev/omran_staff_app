import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_journey_v2.dart';
import '../staff_photo_gallery.dart';
import '../staff_overlays.dart';
import '../staff_scaffold.dart';
import 'manager_contract_screens.dart';
import 'manager_order_actions_screens.dart';
import 'manager_repository.dart';
import '../staff_labels.dart';


/// M-13 طلب · التفاصيل
class ManagerOrderDetailScreen extends ConsumerWidget {
  const ManagerOrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    final m0 = d.valueOrNull ?? const {};
    final o0 = m0['order'] as Map? ?? const {};
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'طلب · ${o0['order_number']}',
      subtitle: statusLabelAr(o0['status']?.toString()),
      loadingRows: 4,
      onRetry: () => ref.invalidate(managerOrderProvider(orderId)),
      children: (m) {
        final o = m['order'] as Map;
        final v = m['version'] as Map? ?? const {};
        final total = (v['total'] as num?)?.toDouble() ?? 0;
        final paid = (m['paid'] as num?)?.toDouble() ?? 0;
        final booking = m['booking'] as Map?;
        return [
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StaffKeyValue(
                      label: 'التصنيف',
                      value: '${m['category_name'] ?? '—'}'),
                  StaffKeyValue(
                      label: 'المقاسات',
                      value: _sizeText(o)),
                  StaffKeyValue(
                      label: 'الميزانية',
                      value: _budgetText(o)),
                  StaffKeyValue(
                      label: 'موعد الزيارة',
                      value: booking == null
                          ? '—'
                          : '${booking['scheduled_at'] ?? ''} · ${booking['status']}'),
                  StaffKeyValue(
                      label: 'الإجمالي',
                      value:
                          '${formatEgpAr(total)} · مدفوع ${formatEgpAr(paid)}'),
                  const SizedBox(height: 8),
                  Text(
                    '${m['category_name'] ?? ''} · ${o['order_number']} ${statusLabelAr(o['status']?.toString())}',
                    style: StaffText.of(context).cardKey,
                  ),
                  Text(
                    '${m['customer_name'] ?? ''} · ${m['phone'] ?? ''} · ${m['area'] ?? ''}',
                    style: StaffText.of(context).cardKey,
                  ),
                ],
              ),
            ),
            Builder(builder: (_) {
              final j = (m['journey'] as Map?) ?? const {};
              final groups =
                  (m['field_groups'] as List?)
                          ?.whereType<RequestFieldGroup>()
                          .toList() ??
                      const <RequestFieldGroup>[];
              return Column(children: [
                StaffJourneyV2Card(
                  level: j['level']?.toString(),
                  placeReady: j['place_ready']?.toString(),
                  budgetBand: j['budget_band']?.toString(),
                  needs: [
                    for (final n in (j['needs'] as List? ?? const []))
                      n.toString(),
                  ],
                  priorities: [
                    for (final p in (j['priorities'] as List? ?? const []))
                      p.toString(),
                  ],
                ),
                if (groups.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  StaffFieldGroupsCard(groups: groups),
                ],
              ]);
            }),
            const SizedBox(height: 12),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'تغيير الحالة',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ManagerStatusChangeScreen(
                          orderId: orderId,
                          currentStatus: o['status']?.toString() ?? ''),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'عرض سعر',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ManagerQuoteDetailScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'العقد',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ManagerContractScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'الصور',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ManagerOrderPhotosScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'المواد',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ManagerOrderMaterialsScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
            ]),
        ];
      },
    );
  }

  static String _sizeText(Map o) {
    if (o['size_mode'] == 'exact') {
      return '${o['width_cm'] ?? ''}×${o['depth_cm'] ?? ''}×${o['height_cm'] ?? ''} سم';
    }
    return o['area_text']?.toString() ?? '—';
  }

  static String _budgetText(Map o) {
    final min = o['budget_min'];
    final max = o['budget_max'];
    if (min == null && max == null) return '—';
    return '${formatEgpAr((min as num?)?.toDouble())} – ${formatEgpAr((max as num?)?.toDouble())}';
  }

  static void _noop() {}
}

/// M-14 صور الطلب
class ManagerOrderPhotosScreen extends ConsumerWidget {
  const ManagerOrderPhotosScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    final m0 = d.valueOrNull ?? const {};
    final photos0 = m0['photos'] as List? ?? const [];
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'صور الطلب',
      subtitle: '${photos0.length} صور',
      loadingRows: 3,
      children: (m) {
        final photos = m['photos'] as List? ?? const [];
        return [
            StaffSectionHeader(title: 'صور العميل · ${photos.length}'),
            StaffPhotoGrid(
              itemCount: photos.length,
              crossAxisCount: 3,
              itemBuilder: (i) {
                final p = photos[i] as Map;
                return _ManagerPhotoThumb(
                    path: p['storage_path'].toString());
              },
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

/// M-15 المواد — بنود عرض السعر الحالي
class ManagerOrderMaterialsScreen extends ConsumerWidget {
  const ManagerOrderMaterialsScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    final m0 = d.valueOrNull ?? const {};
    final o0 = m0['order'] as Map? ?? const {};
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'المواد',
      subtitle: o0['order_number']?.toString() ?? '',
      loadingRows: 4,
      children: (m) {
        final version = m['version'] as Map?;
        return [
            if (version == null)
              const StaffEmptyState(title: 'مفيش عرض سعر للطلب ده')
            else
              ManagerItemsTable(versionId: version['id'].toString()),
        ];
      },
    );
  }

  static void _noop() {}
}

/// M-16 تغيير الحالة

/// صورة مصغّرة من رابط موقّع (request-media).
class _ManagerPhotoThumb extends ConsumerWidget {
  const _ManagerPhotoThumb({required this.path});

  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(staffSignedUrlProvider(staffPhotoKey('request-media', path)));
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFE8DFD4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: url.when(
        data: (u) => ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            u,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.broken_image_outlined),
          ),
        ),
        loading: () => const Center(
            child: CircularProgressIndicator(strokeWidth: 2)),
        error: (_, __) =>
            const Icon(Icons.broken_image_outlined),
      ),
    );
  }
}

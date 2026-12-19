import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_offline_queue.dart';
import '../staff_scaffold.dart';
import 'production_repository.dart';

import '../staff_toast.dart';
// ---------------------------------------------------------------------------
// P-11 الإشعارات
// ---------------------------------------------------------------------------

class ProductionNotificationsScreen extends ConsumerWidget {
  const ProductionNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifs = ref.watch(productionNotificationsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: notifs,
      title: 'الإشعارات',
      loadingRows: 4,
      onClose: staffClose(context),
      subtitleOf: (list) =>
          '${list.where((n) => n['read_at'] == null).length} جداد',
      children: (list) {
        final unread = list.where((n) => n['read_at'] == null).length;
        return [
          StaffCountRow(span: staffCountSpan(context, [
              ('${list.length} إشعارات', true),
              ('$unread جداد', unread > 0),
            ])),
            if (list.isEmpty)
              const StaffEmptyState(title: 'مفيش إشعارات')
            else
              for (final n in list)
                StaffCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              n['type']?.toString() ?? '',
                              style: StaffText.of(context).cardTitle,
                            ),
                          ),
                          if (n['read_at'] == null)
                            const StaffStatusChip(
                                label: 'جديدة', tone: StaffChipTone.amber),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatDateAr(n['created_at']?.toString()),
                        style: StaffText.of(context).timelineTime,
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 12),
            const StaffNote(
              text:
                  'إشعارات جوه التطبيق بس · مفيش رسايل ولا محادثات في دور الإنتاج.',
            ),
        ];
      },
    );
  }

}

// ---------------------------------------------------------------------------
// P-12 بدون اتصال — offline queue
// ---------------------------------------------------------------------------

class ProductionOfflineScreen extends ConsumerStatefulWidget {
  const ProductionOfflineScreen({super.key});

  @override
  ConsumerState<ProductionOfflineScreen> createState() =>
      _ProductionOfflineScreenState();
}

class _ProductionOfflineScreenState
    extends ConsumerState<ProductionOfflineScreen> {
  List<Map<String, dynamic>> _jobs = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final jobs = await StaffOfflineQueue.pending();
      if (mounted) setState(() => _jobs = jobs);
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }

  Future<void> _flush() async {
    setState(() => _busy = true);
    try {
      final (ok, failed) = await StaffOfflineQueue.flush();
      await _load();
      if (mounted) {
        staffToast(
            context,
            failed == 0
                ? 'اتبعت $ok عنصر من الطابور'
                : 'اتبعت $ok · فشل $failed — هيتحاول تاني',
            kind: failed == 0 ? StaffToastKind.ok : StaffToastKind.error);
      }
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
    return StaffScaffold(
      appBar: StaffAppBar(
          title: 'بدون اتصال',
          subtitle: 'الطابور بيتحرك لوحده',
          onClose: () => Navigator.of(context).maybePop()),
      body: StaffBody(children: [
        StaffKpiStrip(items: [
          StaffKpi(label: 'في الطابور', value: '${_jobs.length}'),
        ]),
        const SizedBox(height: 12),
        if (_jobs.isEmpty)
          const StaffEmptyState(title: 'الطابور فاضي')
        else
          for (var i = 0; i < _jobs.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: StaffCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_jobs[i]['label']?.toString() ?? '',
                      style: StaffText.of(context).cardTitle),
                  subtitle: Text(
                    'اتسجّل ${formatDateAr(_jobs[i]['created_at']?.toString())}',
                    style: StaffText.of(context).cardKey,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await StaffOfflineQueue.removeAt(i);
                      _load();
                    },
                  ),
                ),
              ),
            ),
        const SizedBox(height: 8),
        const StaffNote(
          text:
              'المراحل والصور بتتحفظ على الموبايل وبتتبعت لوحدها أول ما النت يرجع.',
        ),
        const SizedBox(height: 16),
        StaffButtonRow(children: [
          Expanded(
            child: StaffButton(
              label: 'ابعت الطابور',
              onPressed: _busy || _jobs.isEmpty ? null : _flush,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: StaffButton(
              label: 'حاول تاني',
              kind: StaffButtonKind.secondary,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ]),
      ]),
    );
  }

}

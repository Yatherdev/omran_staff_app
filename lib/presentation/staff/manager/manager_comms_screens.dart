import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../employee/employee_comm_screens.dart'
    show EmployeeChatScreen, complaintPhotoPaths;
import '../employee/employee_repository.dart'
    show employeeComplaintsProvider;
import '../staff_async.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_photo_gallery.dart';
import 'manager_followup_repository.dart';

// ---------------------------------------------------------------------------
// M-41 المحادثات
// ---------------------------------------------------------------------------

class ManagerConversationsScreen extends ConsumerWidget {
  const ManagerConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convs = ref.watch(managerConversationsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: convs,
      title: 'المحادثات',
      subtitle: 'كل المحادثات',
      loadingRows: 5,
      onRetry: () => ref.invalidate(managerConversationsProvider),
      children: (list) => [
          StaffCountRow(span: staffCountSpan(context, [
            ('${list.length} محادثة', true),
          ])),
          if (list.isEmpty)
            const StaffEmptyState(title: 'مفيش محادثات')
          else
            for (final c in list)
              StaffCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${c['customer_name'] ?? ''} · ${c['order_number'] ?? 'استفسار عام'}',
                    style: StaffText.of(context).tableName,
                  ),
                  subtitle: Text(
                    requestStatusAr(c['status']?.toString()),
                    style: StaffText.of(context).cardKey,
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => c['request_id'] == null
                            ? EmployeeChatScreen(
                                conversationId: c['id'].toString())
                            : EmployeeChatScreen(
                                orderId: c['request_id'].toString()),
                      )),
                ),
              ),
          const SizedBox(height: 12),
          const StaffNote(
            text:
                'المحادثات بتتفتح في تطبيق العمليات، والرد بيتكتب هناك عشان يفضل في نفس الخيط مع العميل.',
          ),
      ],
    );
  }

}

// ---------------------------------------------------------------------------
// M-42/43 الشكاوى
// ---------------------------------------------------------------------------

class ManagerComplaintsScreen extends ConsumerWidget {
  const ManagerComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final complaints = ref.watch(employeeComplaintsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: complaints,
      title: 'الشكاوى',
      subtitle: 'كل الشكاوى',
      loadingRows: 4,
      children: (list) => [
          StaffCountRow(span: staffCountSpan(context, [
            ('${list.where((c) => c['status'] == 'open').length} مفتوحة', true),
          ])),
          StaffTable(
            columns: const [
              StaffTableColumn(header: 'التذكرة', flex: 1),
              StaffTableColumn(header: 'الموضوع', flex: 3),
              StaffTableColumn(header: 'الصور', flex: 1),
              StaffTableColumn(header: 'الحالة', flex: 2),
            ],
            rows: [
              for (final c in list)
                [
                  staffCellCode(
                      context, c['order_number']?.toString() ?? 'استفسار عام'),
                  staffCellText(context, 
                      '${complaintKindAr(c['kind']?.toString())} · ${c['description'] ?? ''}'),
                  staffCellText(
                      context,
                      complaintPhotoPaths(c['photo_paths']).isEmpty
                          ? '—'
                          : formatCountAr(
                              complaintPhotoPaths(c['photo_paths']).length)),
                  staffCellText(
                      context, complaintStatusAr(c['status']?.toString())),
                ],
            ],
            onRowTap: (i) => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ManagerComplaintScreen(
                    complaintId: list[i]['id'].toString()),
              ),
            ),
          ),
      ],
    );
  }

}


/// شكوى بالتفاصيل وصورها — المدير بيقرا بس.
class ManagerComplaintScreen extends ConsumerWidget {
  const ManagerComplaintScreen({super.key, required this.complaintId});

  final String complaintId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final complaints = ref.watch(employeeComplaintsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: complaints,
      title: 'شكوى',
      subtitle: 'التفاصيل والصور',
      loadingRows: 3,
      onRetry: () => ref.invalidate(employeeComplaintsProvider),
      children: (list) {
        final c = list.firstWhere((x) => x['id'] == complaintId,
            orElse: () => <String, dynamic>{});
        if (c.isEmpty) {
          return const [StaffEmptyState(title: 'الشكوى مش موجودة')];
        }
        final photos = complaintPhotoPaths(c['photo_paths']);
        final note = (c['staff_note'] as String?)?.trim() ?? '';
        return [
          StaffKeyValueCard(
            title: c['order_number']?.toString() ?? 'استفسار عام',
            rows: [
              StaffKeyValue(
                  label: 'النوع',
                  value: complaintKindAr(c['kind']?.toString())),
              StaffKeyValue(
                  label: 'الحالة',
                  value: complaintStatusAr(c['status']?.toString())),
              StaffKeyValue(
                  label: 'التاريخ',
                  value: formatDateArOr(c['created_at']?.toString())),
              StaffKeyValue(
                  label: 'الوصف',
                  value: c['description']?.toString() ?? '',
                  isLast: true),
            ],
          ),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 16),
            StaffRemotePhotoGrid(
              paths: photos,
              bucket: 'complaint-media',
            ),
          ],
          if (note.isNotEmpty) ...[
            const SizedBox(height: 16),
            StaffNote(text: 'ردّك: $note'),
          ],
        ];
      },
    );
  }
}

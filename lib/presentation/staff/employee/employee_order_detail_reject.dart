part of 'employee_order_detail_screen.dart';


// ---------------------------------------------------------------------------
// «رجع للمراجعة بسبب»
// ---------------------------------------------------------------------------

Future<void> _openRejectSheet(BuildContext context, String orderId) async {
  final reason = await staffShowSheet<String>(
    context,
    title: 'رجع للمراجعة بسبب',
    onClose: () => Navigator.of(context).pop(),
    child: const _RejectReasonSheet(),
  );
  final text = reason?.trim() ?? '';
  if (text.isEmpty) return;
  if (!context.mounted) return;
  try {
    await rejectEmployeeRequest(orderId, text);
    if (!context.mounted) return;
    staffToast(context, 'الطلب رجع للعميل', kind: StaffToastKind.ok);
  } catch (error) {
    if (!context.mounted) return;
    staffToast(context, staffErrorMessage(error), kind: StaffToastKind.error);
  }
}

class _RejectReasonSheet extends StatefulWidget {
  const _RejectReasonSheet();

  @override
  State<_RejectReasonSheet> createState() => _RejectReasonSheetState();
}

class _RejectReasonSheetState extends State<_RejectReasonSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _controller.text.trim().isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          maxLines: 4,
          style: StaffText.of(context).cardBody,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'اكتب السبب اللي هيوصل للعميل',
          ),
        ),
        const SizedBox(height: AppSpace.x3),
        _AccentButton(
          label: 'ابعت السبب',
          onPressed: canSend
              ? () => Navigator.of(context).pop(_controller.text.trim())
              : null,
        ),
      ],
    );
  }
}

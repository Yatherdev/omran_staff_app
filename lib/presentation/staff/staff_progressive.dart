import 'package:flutter/material.dart';

/// تحميل تدريجي صامت: أول [batch] عنصر بيترسموا، ولما آخر القايمة يوصل
/// للشاشة بيتضاف [batch] كمان. مفيش زرار ولا شكل جديد.
class StaffProgressive extends StatefulWidget {
  const StaffProgressive({
    super.key,
    required this.items,
    required this.builder,
    this.batch = 50,
  });

  final List<dynamic> items;
  final Widget Function(dynamic item) builder;
  final int batch;

  @override
  State<StaffProgressive> createState() => _StaffProgressiveState();
}

class _StaffProgressiveState extends State<StaffProgressive> {
  late int _shown = widget.batch;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final count = _shown < items.length ? _shown : items.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < count; i++) widget.builder(items[i]),
        if (count < items.length)
          _MoreSentinel(
            onVisible: () {
              if (!mounted) return;
              setState(() => _shown += widget.batch);
            },
          ),
      ],
    );
  }
}

/// بيتنادى لما يتمرسم — يعني المستخدم وصل لآخر اللي مترسم.
class _MoreSentinel extends StatefulWidget {
  const _MoreSentinel({required this.onVisible});
  final VoidCallback onVisible;

  @override
  State<_MoreSentinel> createState() => _MoreSentinelState();
}

class _MoreSentinelState extends State<_MoreSentinel> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onVisible();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox(height: 1);
}

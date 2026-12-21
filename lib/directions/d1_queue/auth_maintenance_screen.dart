// اتجاه ١ — صيانة: التطبيق متوقف مؤقتًا، وبيقول إمتى يرجع.

import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/staff_scaffold.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';

class D1MaintenanceScreen extends StatelessWidget {
  const D1MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const StaffScaffold(
      appBar: StaffAppBar(title: 'صيانة'),
      body: D1Empty(
        title: 'التطبيق تحت الصيانة',
        message: 'بنحدّث حاجة بسيطة — جرّب تاني بعد شوية. شغلك المحفوظ مش هيضيع.',
      ),
    );
  }
}

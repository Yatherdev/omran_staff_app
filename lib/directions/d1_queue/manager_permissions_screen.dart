// اتجاه ١ — الصلاحيات: مين يقدر يعمل إيه.

import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/staff_scaffold.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerPermissionsScreen extends StatelessWidget {
  const D1ManagerPermissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const rows = [
      ('الموظف', 'يرد على العملاء · يسعّر · يسجّل دفعات · يسلّم'),
      ('مسؤول الإنتاج', 'يسجّل المراحل · يرفع صور · يسجّل تأخير'),
      ('المدير', 'يشوف كل حاجة · يراجع الإثباتات · يوقف حساب'),
      ('مسؤول الموارد', 'الكتالوج · المصنّعين · سعر اللوح'),
    ];
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'الصلاحيات', subtitle: 'كل دور ويعمله إيه'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
        children: [
          for (final r in rows) ...[
            D1Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.$1, style: StaffText.of(context).s(14, FontWeight.w700, AppColors.heading)),
                  const SizedBox(height: 4),
                  Text(r.$2,
                      style: StaffText.of(context).s(12.5, FontWeight.w400, AppColors.staffLabel)),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

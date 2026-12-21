// حارس: كل عمود التطبيق بيسأل عنه لازم يكون موجود في القاعدة.
//
// الأعمدة متسجلة في tool/schema_snapshot.json (بيتولّد من migrations تطبيق
// العميل — ملف tool/refresh_schema.py). لو حد كتب `.eq('statuss')` الاختبار
// هيمسكه بدل ما الشاشة ترجع فاضية أو تجيب خطأ من PostgREST.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _filters = [
  'eq',
  'neq',
  'order',
  'is_',
  'gt',
  'gte',
  'lt',
  'lte',
  'inFilter',
  'filter',
  'contains',
  'textSearch',
];

void main() {
  test('كل الأعمدة اللي في الكود موجودة في القاعدة', () {
    final schema = <String, Set<String>>{};
    final raw = jsonDecode(File('tool/schema_snapshot.json').readAsStringSync())
        as Map<String, dynamic>;
    raw.forEach((table, cols) {
      schema[table] = (cols as List).map((c) => c.toString()).toSet();
    });

    final problems = <String>[];
    final fromRe = RegExp(r"\.from\(\s*'([a-z_0-9]+)'\s*\)");
    final filterRe = RegExp("\\.(${_filters.join('|')})\\(\\s*'([a-z_0-9]+)'");
    final selectRe = RegExp(r"\.select\(\s*'([^']*)'");

    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final src = file.readAsStringSync();
      for (final m in fromRe.allMatches(src)) {
        final table = m.group(1)!;
        final cols = schema[table];
        if (cols == null) continue; // جدول/فيو بره الـsnapshot
        var rest = src.substring(m.end);
        if (rest.length > 900) rest = rest.substring(0, 900);
        final cut = [rest.indexOf('.from('), rest.indexOf(';')]
            .where((i) => i >= 0)
            .fold(rest.length, (a, b) => a < b ? a : b);
        final chunk = rest.substring(0, cut);
        final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;

        for (final f in filterRe.allMatches(chunk)) {
          if (!cols.contains(f.group(2))) {
            problems.add('${file.path}:$line  $table.${f.group(2)}  (.${f.group(1)})');
          }
        }
        final sel = selectRe.firstMatch(chunk);
        if (sel != null) {
          final text = sel.group(1)!;
          if (!text.contains('(') && !text.contains('*') && !text.contains(':')) {
            for (final part in text.split(',')) {
              final name = part.trim().split('::').first.trim();
              if (RegExp(r'^[a-z_0-9]+$').hasMatch(name) && !cols.contains(name)) {
                problems.add('${file.path}:$line  $table.$name  (select)');
              }
            }
          }
        }
      }
    }

    expect(problems, isEmpty,
        reason: 'أعمدة مش موجودة في القاعدة:\n${problems.join('\n')}');
  });
}

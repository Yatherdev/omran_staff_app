#!/usr/bin/env python3
"""بيجدّد tool/schema_snapshot.json من migrations تطبيق العميل.

    python3 tool/refresh_schema.py ../customer/supabase/migrations

الحارس test/schema_columns_test.dart بيقارن كود التطبيق بالـsnapshot ده،
فلو القاعدة اتغيرت شغّل السكربت ده تاني وارفع الفرق.
"""
import glob
import json
import os
import re
import sys


def split_top(body):
    parts, depth, cur = [], 0, ''
    for ch in body:
        if ch == '(':
            depth += 1
        if ch == ')':
            depth -= 1
        if ch == ',' and depth == 0:
            parts.append(cur)
            cur = ''
        else:
            cur += ch
    parts.append(cur)
    return parts


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else '../customer/supabase/migrations'
    cols = {}
    for path in sorted(glob.glob(os.path.join(root, '*.sql'))):
        s = open(path, encoding='utf-8', errors='ignore').read()
        for m in re.finditer(
                r'create\s+table\s+(?:if\s+not\s+exists\s+)?(?:public\.)?(\w+)\s*\(',
                s, re.I):
            table = m.group(1).lower()
            i, depth, start = m.end(), 1, m.end()
            while i < len(s) and depth:
                if s[i] == '(':
                    depth += 1
                elif s[i] == ')':
                    depth -= 1
                i += 1
            for part in split_top(s[start:i - 1]):
                part = part.strip()
                if not part or re.match(
                        r'^(constraint|primary|foreign|unique|check|exclude)\b',
                        part, re.I):
                    continue
                name = part.split()[0].strip('"')
                if re.match(r'^\w+$', name):
                    cols.setdefault(table, set()).add(name.lower())
        for m in re.finditer(
                r'alter\s+table\s+(?:if\s+exists\s+)?(?:only\s+)?(?:public\.)?(\w+)([^;]*);',
                s, re.I):
            table, body = m.group(1).lower(), m.group(2)
            for a in re.finditer(r'add\s+column\s+(?:if\s+not\s+exists\s+)?(\w+)', body, re.I):
                cols.setdefault(table, set()).add(a.group(1).lower())
            for a in re.finditer(r'rename\s+column\s+(\w+)\s+to\s+(\w+)', body, re.I):
                cols.setdefault(table, set()).discard(a.group(1).lower())
                cols[table].add(a.group(2).lower())
            for a in re.finditer(r'drop\s+column\s+(?:if\s+exists\s+)?(\w+)', body, re.I):
                cols.setdefault(table, set()).discard(a.group(1).lower())

    out = {k: sorted(v) for k, v in sorted(cols.items())}
    dest = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'schema_snapshot.json')
    with open(dest, 'w', encoding='utf-8') as fh:
        json.dump(out, fh, ensure_ascii=False, indent=1)
    print(f'{len(out)} جدول، {sum(len(v) for v in out.values())} عمود → {dest}')


if __name__ == '__main__':
    main()

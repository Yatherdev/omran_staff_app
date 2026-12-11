# SHARED_CODE — files copied from the customer app (omran)

These files are **copies**, not imports. The staff app never reaches into
`omran/lib`. When a change lands on either side, copy it to the other side
**by hand in the same change**.

| Copy in omran_staff | Source in omran | Synced |
|---|---|---|
| `lib/presentation/theme/colors.dart` | `lib/presentation/theme/colors.dart` | 2026-12-08 |
| `lib/core/formatters.dart` | `lib/core/formatters.dart` | 2026-12-08 |
| `lib/core/env.dart` | `lib/core/env.dart` | 2026-12-08 |
| `lib/presentation/widgets/*.dart` | `lib/presentation/widgets/*.dart` | 2026-12-08 |
| `lib/presentation/theme/spacing.dart` | `lib/presentation/theme/spacing.dart` | 2026-12-08 |
| `lib/presentation/theme/typography.dart` | `lib/presentation/theme/typography.dart` | 2026-12-08 |
| `lib/core/enums.dart` | `lib/core/enums.dart` | 2026-12-08 |
| `lib/data/realtime.dart` | `lib/data/realtime.dart` | 2026-12-08 |

Notes:

- `colors.dart` carries the staff-only tokens (`ground`, `walnut`,
  `onWalnut`, `appBarSubtitle`, `amberNote*`, `statusGreen*`,
  `statusRed*`, `tableGrid`, `inputBorder`, `disabledText`,
  `placeholderIcon`, `sheetShadow`, `photoPlaceholder`, `signatureDash`)
  appended at the bottom; the customer app does not have them.
- `formatters.dart` carries the Arabic-Indic helpers (`formatEgpAr`,
  `formatNumberAr`, `formatPercentAr`, `parseDigits`, `toArabicDigits`)
  appended at the bottom; the customer app does not have them.
- `staff_type.dart` and everything under `lib/presentation/staff/` are
  staff-only — they have no counterpart in omran.
- The backend is shared: `omran/supabase/migrations` and
  `omran/docs/BACKEND_CONTRACT.md` are the only files touched inside
  omran, and only when a migration asks for it.

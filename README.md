# Omran Staff — تطبيق فريق العمل

تطبيق **Flutter** لإدارة فريق شركة Omran (أثاث وتجهيزات). الواجهة عربية بالكامل (RTL) ومصممة للاستخدام على **التابلت** داخل الورشة/المكتب.

يتصل بنفس مشروع **Supabase** بتاع تطبيق العملاء — الـ backend واحد، والفرق في طبقة العرض والصلاحيات.

---

##Roles & المناطق

بعد تسجيل الدخول، التطبيق بيحدد منطقة كل موظف تلقائيًا من أدواره في `staff_roles`:

| المنطقة | الأدوار | المسؤولية |
|---|---|---|
| **المدير** `manager` | `owner`, `management` | كل الطلبات والفلوس والمتابعة + إدارة الفريق + الصلاحيات + التقارير |
| **الموظف** `employee` | `expert`, `customer_service` | مراجعة الطلبات، معاينتها، كتابة عروض الأسعار، المحادثات، الشكاوى |
| **الإنتاج** `production` | `carpenter`, `workshop_worker` | أوامر التصنيع، تحديث المراحل، الطابور بدون اتصال |
| **الموارد** `resources` | `resources` | كتالوج الخامات والألوان والمصنّعين |

> كل خبير وخدمة عملاء بيشوف **كل الطلبات** (مفيش تقسيم بينهم).

---

## المميزات

- **Journey v2** — عرض حقول الطلب الجديدة: المستوى، جاهزية المكان، شريحة الميزانية، الاحتياجات والأولويات (شرائح)، والقياسات مجمّعة بالغرفة للطلبات المجمّعة (bundle) مع badge المصدر: مقيس / تقديري / مش معروف.
- **إدارة الموظفين** — إنشاء/تعديل/إيقاف حسابات الموظفين (للمالك) عبر RPCs آمنة (`admin_create_staff`, `admin_update_staff`).
- **سحب للتحديث** — RefreshIndicator على كل شاشات البيانات.
- **Toasts زجاجية** — نظام موحّد لعرض الأخطاء والنجاح.
- **Timeouts** — ٢٠ ثانية على كل نداءات Supabase (مفيش hanging).
- **Realtime** — تحديث فوري للبيانات عبر Supabase Realtime.
- **Offline queue** — الإنتاج يقدر يسجل مراحل/صور بدون اتصال وتتزامن لاحقًا.
- **البوابة الأمنية** — `my_app_kind()` + `staff_members.is_active` + RLS على مستوى الداتابيز.

---

## التقنيات

| الطبقة | التقنية |
|---|---|
| Framework | Flutter (Dart 3.9+) |
| State Management | Riverpod (`FutureProvider` / `Provider`) |
| Backend | Supabase (Auth + Postgres + RLS + Realtime + Storage) |
| Navigation | `go_router` |
| Fonts | IBM Plex Sans Arabic |

---

## التشغيل

```bash
# تثبيت المكتبات
flutter pub get

# تشغيل (debug)
flutter run

# بناء APK
flutter build apk --debug
```

### الإعدادات (compile-time)

المشروع بيقرأ من `lib/core/env.dart` — القيم الافتراضية شغالة على مشروع الـ dev، وممكن تتجاوزها:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_xxx \
  --dart-define=FLAVOR=prod
```

> الـ anon key public by design — مفيش secrets في الكود.

---

## هيكل المشروع

```
lib/
├── main.dart                  # entry point + Supabase init
├── core/
│   ├── env.dart               # SUPABASE_URL / ANON_KEY / FLAVOR
│   ├── boot_log.dart          # diagnostic logging (للتطوير)
│   └── formatters.dart        # تنسيق الأسعار والتواريخ
├── data/
│   └── auth_repository.dart   # auth state + sign in/out
└── presentation/
    ├── theme/                 # الألوان والخطوط (staff_type.dart)
    └── staff/
        ├── staff_router.dart  # GoRouter + session gate + role areas
        ├── staff_session.dart # البوابة: my_app_kind + staff_members + roles
        ├── staff_journey_v2.dart # عرض بيانات journey v2 المشتركة
        ├── staff_*.dart       # مكونات UI مشتركة (scaffold, cards, toast...)
        ├── auth/              # login + account screens
        ├── employee/          # شاشات الموظف (طلبات، مراجعة، سعر، محادثات)
        ├── manager/           # شاشات المدير (طلبات، فلوس، فريق، تقارير)
        ├── production/        # شاشات الإنتاج (مراحل، تسليم، offline)
        └── resources/         # شاشات الموارد (كتالوج، مصنّعين)
```

---

## الـ Backend

- المشروع التوأم (العميل + migrations): `G:\Depi Project\omran`
- الـ migrations في `supabase/migrations/` — آخرها `20261208000035`
- مفيش Supabase CLI على الجهاز — الـ migrations بتتطبق يدويًا من **SQL Editor**
- الـ RPCs المستخدمة من التطبيق: `my_app_kind`, `has_permission`, `has_role`, `is_staff`, `can_view_request`, `owns_request`, `admin_create_staff`, `admin_update_staff`, `submit_order_review`, `staff_save_quote`, `ensure_request_conversation`، وغيرها.

---

## الفحص قبل الـ commit

```bash
flutter analyze        # صفر errors
flutter test           # الاختبارات الموجودة
```

# ProductHub — شرح فكرة المشروع وأهدافه

## 1. فكرة المشروع

**ProductHub** تطبيق موبايل لكتالوج المنتجات. يفتح المستخدم التطبيق، يتعرّف على
المزايا في شاشات Onboarding، ينشئ حسابًا، ثم يستعرض المنتجات القادمة من قاعدة
بيانات MySQL عبر Laravel REST API، يفتح تفاصيل أي منتج، يضيف ما يعجبه إلى
المفضلة، ويدير ملفه الشخصي ثم يخرج من حسابه.

المشروع مكوّن من **ثلاث طبقات مستقلة**:

| الطبقة | التقنية | المسؤولية |
|--------|---------|-----------|
| العرض | Flutter + Dart | الشاشات، التحقق من المدخلات، التنقل، حفظ الجلسة |
| الخدمة | Laravel + PHP REST API | التحقق، المصادقة، الصلاحيات، إرسال OTP، تنسيق JSON |
| البيانات | MySQL | تخزين المستخدمين والمنتجات والمفضلة وأكواد التحقق |

## 2. لماذا هذا التقسيم؟

- Flutter **لا يعرف** شيئًا عن قاعدة البيانات، ولا يحتوي أي منتج مكتوب داخل الكود.
  كل منتج يظهر في الشاشة جاء من `GET /api/products`.
- Laravel هو الجهة الوحيدة التي تتحدث مع MySQL، وهو من يقرر من يحق له رؤية
  البيانات (Sanctum Token + Middleware).
- تغيير قاعدة البيانات أو منطق التحقق لا يتطلب تعديل التطبيق، والعكس صحيح.

## 3. أهداف المشروع

1. تطبيق Flutter حقيقي متصل بخادم حقيقي، وليس واجهات ثابتة.
2. مصادقة كاملة: تسجيل حساب، دخول، خروج، وحفظ الجلسة.
3. استعادة كلمة المرور بكود OTP يُرسل بالبريد من Laravel Notifications.
4. عرض بيانات فعلية من MySQL مع حالات التحميل والخطأ وعدم وجود بيانات.
5. مفضلة محفوظة في قاعدة البيانات لكل مستخدم على حدة.
6. كود بسيط قابل للشرح في المناقشة، مبني على مفاهيم Dart/Flutter/Laravel المدروسة.

## 4. نطاق المشروع (Scope)

**داخل النطاق:**

- Splash + Onboarding (3 صفحات) + Sign Up + Login.
- Forgot Password → Verify Code → Reset Password.
- Home (بحث + قائمة) + Product Details.
- Favorites (إضافة/إزالة/عرض).
- Profile + Logout.
- Bottom Navigation بثلاث صفحات.
- أيقونة تطبيق مخصصة عبر `flutter_launcher_icons`.
- 12 endpoint في Laravel، مع Validation و Sanctum.

**خارج النطاق (عن قصد):**

- سلة شراء ودفع إلكتروني — غير مطلوب في ملف المتطلبات.
- لوحة تحكم إدارية للمنتجات — يمكن إضافتها لاحقًا عبر seeder أو API.
- إشعارات Push — المتطلب ذكر البريد الإلكتروني فقط.

## 5. رحلة المستخدم

```
تشغيل التطبيق
   ↓
Splash (شعار + انتظار قصير)
   ↓
هل أُكمل Onboarding؟  ── لا ──→ Onboarding (3 صفحات) ──→ Login
   │ نعم
   ↓
هل يوجد Token محفوظ؟  ── لا ──→ Login → (Sign Up | Forgot Password)
   │ نعم
   ↓
Main (Home | Favorites | Profile)
   ↓
Logout → POST /api/logout → حذف Token → Login
```

## 6. ماذا يحدث عند كل عملية؟

| العملية | التطبيق | Laravel | MySQL |
|---------|---------|---------|-------|
| إنشاء حساب | يرسل JSON | `RegisterRequest` يتحقق، ينشئ المستخدم، يصدر Token | `INSERT users` + `personal_access_tokens` |
| تسجيل الدخول | يرسل البريد وكلمة المرور | `Hash::check` ثم إصدار Token | `SELECT users` |
| استعادة كلمة المرور | يرسل البريد | يولّد OTP، يخزّن hash، يرسل Notification | `INSERT password_reset_codes` |
| التحقق من الكود | يرسل البريد والكود | يقارن `Hash::check`، ينشئ `reset_token` | `UPDATE password_reset_codes` |
| تعيين كلمة مرور جديدة | يرسل البريد + `reset_token` | يتحقق من التوكن، يحدّث كلمة المرور، يحذف كل التوكنات | `UPDATE users` + `DELETE tokens` |
| عرض المنتجات | `GET /api/products` | يقرأ المنتجات ومفضلة المستخدم | `SELECT products`, `SELECT favorites` |
| إضافة للمفضلة | `POST /api/favorites/{id}` | يربط المنتج بالمستخدم الحالي | `INSERT favorites` |
| تسجيل الخروج | `POST /api/logout` | يحذف التوكن الحالي | `DELETE personal_access_tokens` |

## 7. ما يحتاج إعدادًا من الطالب

| البند | أين | لماذا |
|-------|-----|-------|
| اتصال MySQL | `laravel_backend/.env` | اسم المستخدم وكلمة المرور خاصة بجهازك |
| `php artisan key:generate` | بعد `cp .env.example .env` | مفتاح تشفير التطبيق |
| SMTP للبريد | `.env` (`MAIL_*`) | لإرسال OTP إلى بريد حقيقي. الافتراضي `log` يكتب الرسالة في ملف |
| عنوان API في Flutter | `--dart-define=API_BASE_URL=...` | يختلف بين المحاكي والهاتف |
| توليد مجلدات Android/iOS | `flutter create ... .` | ملفات البناء تُولّد بإصدار Flutter لديك |
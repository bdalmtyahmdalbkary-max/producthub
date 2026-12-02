# أسئلة المناقشة المتوقعة وإجاباتها

> كل إجابة مرتبطة بملف أو دالة موجودة فعليًا في المشروع، لا إجابة نظرية عامة.

## أولًا: أسئلة عامة عن فكرة المشروع

**1. ما فكرة مشروعك؟**
تطبيق موبايل باسم ProductHub لكتالوج المنتجات: المستخدم ينشئ حسابًا، يستعرض
منتجات مخزنة في MySQL عبر Laravel REST API، يفتح تفاصيل أي منتج، يضيفه إلى
المفضلة، ويدير ملفه الشخصي.

**2. لماذا اخترت هذه الفكرة؟**
لأنها تغطي كل متطلبات المقرر في وقت واحد: مصادقة، استعادة كلمة مرور بـ OTP،
جلب بيانات من API، عرض قائمة وتفاصيل، تخزين محلي لحالة الدخول.

**3. ما الأجزاء الثلاثة للمشروع؟**
`flutter_app/` للواجهة، `laravel_backend/` للـ API، وقاعدة بيانات MySQL
`producthub_db`. إضافة إلى `docs/` للتوثيق.

**4. أين البيانات التي تظهر في التطبيق؟**
في جدول `products` داخل MySQL. تطبيق Flutter لا يحتوي أي منتج مكتوب يدويًا؛
يستدعي `GET /api/products` ويعرض النتيجة.

**5. كيف ينتقل التطبيق بين الشاشات؟**
عبر `Navigator`:
- مسارات مسمّاة في `lib/app.dart` (`/login`, `/register`, `/forgot`, `/main`).
- `MaterialPageRoute` للشاشات التي تحتاج تمرير بيانات (`VerifyCodeScreen`،
  `ResetPasswordScreen`، `ProductDetailsScreen`).

**6. ماذا يحدث عند فتح التطبيق؟**
`SplashScreen` تنتظر 1.6 ثانية، تقرأ من SharedPreferences:
إن لم يكتمل Onboarding → Onboarding، وإن وُجد توكن → Home، وإلا → Login.

**7. لماذا `pushReplacement` في Splash؟**
حتى لا يستطيع المستخدم الرجوع إلى شاشة البداية بزر Back بعد الانتقال منها.

**8. ما هو المسار الطبيعي الكامل للمستخدم؟**
Splash → Onboarding → Login/Sign Up → Home → Product Details → المفضلة →
Profile → Logout → Login.

**9. ما الذي يحتاج إعدادًا منك قبل التشغيل؟**
بيانات MySQL في `.env`، `php artisan key:generate`، عنوان API في Flutter عبر
`--dart-define`، وإعداد SMTP إن أردت بريدًا حقيقيًا.

**10. كيف يعمل التطبيق على هاتف حقيقي؟**
أشغّل Laravel على `0.0.0.0:8000`، وأبني Flutter بعنوان IP الجهاز:
`flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api`.

## ثانيًا: أسئلة Dart

**11. ما الفرق بين `var` و`final` و`const`؟**
- `var` نوعه يُستنتج ويمكن تغيير قيمته.
- `final` يُعيَّن مرة واحدة وقت التشغيل.
- `const` ثابت وقت الترجمة.
في `app_config.dart` استخدمت `static const String apiBaseUrl` لأن العنوان ثابت
وقت البناء، وفي `verify_code_screen.dart` استخدمت `late int _secondsLeft` لأن
القيمة تأتي من `widget` وقت التشغيل.

**12. أين استخدمت Null Safety؟**
في `api_client.dart`:
`String? Function()? tokenProvider;` — الدالة قد تكون `null`.
وفي `Product.fromJson`: `(json['price'] as num?)?.toDouble() ?? 0` — إذا كانت
القيمة غائبة نستخدم صفرًا بدل الانهيار.

**13. ما الفرق بين `final` في Dart و`const`؟**
`final` تُحسب مرة واحدة عند التشغيل ويمكن أن تأتي من دالة، أما `const` فقيمتها
معروفة للمصرّف ولا تُنشئ كائنًا جديدًا في كل مرة.

**14. أين استخدمت List؟**
في `ProductService.fetchProducts` نُعيد `List<Product>`، وفي كل شاشة قائمة
نستخدم `ListView.builder`.

**15. هل استخدمت Set؟**
نعم في المنطق: `favoriteIds` تُستخدم مع `in_array` في Laravel، وفي Dart عمليًا
نستخدم قائمة لأن الترتيب مطلوب للعرض. `Set` مناسب عند الحاجة لمنع التكرار فقط.

**16. ما هي الدوال التي كتبتها؟**
`Validators.name/email/password/confirmPassword/code`، ودوال الخدمات مثل
`fetchProducts` و`addFavorite`، ودوال الواجهة `_submit` و`_toggleFavorite`.

**17. كيف تعمل class في مشروعك؟**
`Product` و`User` نماذج بيانات (`final` fields + `fromJson`)، و`ApiClient` صنف
يملك `http.Client` ودوال `get/post/delete`، و`AuthProvider` صنف يمتد
`ChangeNotifier`.

**18. ما هو `async/await` ولماذا تحتاجه؟**
`await` تنتظر نتيجة `Future` دون تجميد الواجهة. استخدمته في كل طلب شبكة، مثل
`await authService.login(...)`، وفي قراءة SharedPreferences.

**19. ما الفرق بين `Future` و`Stream`؟**
`Future` قيمة واحدة مستقبلية (استجابة HTTP مثلًا)، و`Stream` سلسلة قيم متتالية.
المشروع يحتاج `Future` فقط، لذلك لم أستخدم `Stream`.

**20. ما معنى `late`؟**
متغير يُعلَن دون قيمة ويجب تعيينه قبل أول قراءة. استخدمته في
`late Future<List<Product>> _future;` لأن التعيين يحدث في `initState`.

**21. لماذا `mounted` قبل كل `setState` بعد `await`؟**
لأن الشاشة قد تُغلق أثناء انتظار الشبكة؛ استخدام `context` بعدها يسبب خطأ.
مثال: `if (!mounted) return;` في `login_screen.dart`.

**22. ما فائدة `required` في الـ constructor؟**
تفرض تمرير القيمة، فلا يُنشأ كائن ناقص. مثال:
`ApiException({required this.message, ...})`.

## ثالثًا: أسئلة Flutter

**23. ما الفرق بين StatelessWidget وStatefulWidget؟**
`StatelessWidget` لا تتغير بعد البناء (`ProfileScreen` تعتمد على `AuthScope`)،
و`StatefulWidget` تملك حالة داخلية (`LoginScreen`, `HomeScreen`,
`OnboardingScreen`).

**24. أين استخدمت `Scaffold` و`AppBar`؟**
كل شاشة تحتوي `Scaffold`. `AppBar` موجودة في شاشات الدخول والتسجيل و`MainScreen`
(عنوانها يتغير حسب التبويب) و`ProductDetailsScreen`.

**25. أين استخدمت Row وColumn؟**
`Row` في صف السعر والتصنيف داخل `ProductCard` وفي رأس `ProfileScreen`.
`Column` في كل نموذج لإدخال الحقول رأسيًا.

**26. ما الفرق بين Container وSizedBox وPadding؟**
`Container` للزينة والخلفية والحدود، `SizedBox` لمسافة أو حجم ثابت فقط،
`Padding` لإضافة مسافة داخلية. استخدمت `SizedBox(height: 18)` بين الحقول
و`Container` لبطاقة البروفايل المتدرجة.

**27. كيف بنيت النماذج؟**
`Form` + `GlobalKey<FormState>` + `TextFormField` عبر `AppTextField`.
عند الضغط: `_formKey.currentState?.validate()` تُشغّل كل الـ validators.

**28. ما الفرق بين `TextFormField` و`TextField`؟**
`TextFormField` يدعم `validator` والتكامل مع `Form`، لذلك استخدمته في كل
النماذج. `TextField` استخدمته في حقل البحث في `HomeScreen` لأنه لا يحتاج تحققًا.

**29. كيف يُظهر/يُخفي كلمة المرور؟**
داخل `AppTextField` حالة `_hidden`، وزر `suffixIcon` يبدّلها:
`Icons.visibility_off_outlined` / `Icons.visibility_outlined`.

**30. لماذا `ListView.builder` بدل `Column`؟**
`ListView.builder` يبني العناصر الظاهرة فقط، فيبقى الأداء جيدًا مع قوائم طويلة،
بينما `Column` يبني كل العناصر دفعة واحدة.

**31. ما فائدة `FutureBuilder`؟**
يربط واجهة بـ `Future` ويعطي `ConnectionState.waiting` أثناء الانتظار،
و`hasError` عند الفشل، و`data` عند النجاح. استخدمته في `HomeScreen` و
`FavoritesScreen`.

**32. ماذا يحدث إذا كان `snapshot.data` فارغًا؟**
نعرض `EmptyState` برسالة مختلفة: «The catalog is empty» أو «No products match
"..."» مع زر Refresh أو Clear search.

**33. ما فائدة `IndexedStack` في MainScreen؟**
يحافظ على حالة الصفحات الثلاث عند التبديل بينها، فلا يُعاد تحميل Home كل مرة.

**34. كيف تعمل `NavigationBar`؟**
`selectedIndex: _index` و`onDestinationSelected: _onTabSelected`. عند اختيار
Favorites نستدعي `_favoritesKey.currentState?.reload()` لتحديث البيانات.

**35. كيف تستخدم `Navigator` في المشروع؟**
`push` لفتح شاشة مع الرجوع، `pushReplacement` لاستبدال (Splash → Login)،
`pushNamedAndRemoveUntil` بعد الدخول أو الخروج لمسح سجل التنقل.

**36. كيف جعلت التصميم متجاوبًا؟**
استخدمت `SingleChildScrollView` مع `SafeArea` و`Expanded`/`Flexible` و
`double.infinity` في الأزرار، و`AspectRatio` لصورة المنتج، فلا ينكسر التخطيط
على الشاشات الصغيرة أو عند ظهور لوحة المفاتيح.

**37. ما فائدة `Hero` في صفحة المنتج؟**
انتقال سلس لصورة المنتج من القائمة إلى صفحة التفاصيل بنفس الـ tag
`'product-${id}'`.

**38. كيف تظهر رسائل الخطأ للمستخدم؟**
`showAppSnackBar` في `lib/utils/snack.dart`، لون أحمر عند `isError: true`،
ونص أول خطأ تحقق من الحقل (`error.firstErrorFor('email')`).

## رابعًا: أسئلة Laravel

**39. ما وظيفة `routes/api.php`؟**
تعريف كل مسارات `/api`. المسارات العامة قبل مجموعة `auth:sanctum`، والمحمية
داخلها.

**40. ما الفرق بين Controller وModel؟**
`Model` يمثل جدولًا وقواعده وعلاقاته (`User`, `Product`)، و`Controller` ينفّذ
منطق الطلب ويُعيد استجابة JSON (`AuthController`, `ProductController`).

**41. أين التحقق من البيانات؟**
في `app/Http/Requests/Api/*Request.php`. مثال `RegisterRequest`:
`'email' => ['required','email','unique:users,email']`. Laravel يرفض الطلب
قبل دخول الكنترولر ويعيد 422 مع `errors`.

**42. ما فائدة `$fillable`؟**
حماية من Mass Assignment: تحدد الحقول القابلة للتعبئة الجماعية، فلا يستطيع
مستخدم إرسال `is_admin` وتغييره.

**43. ما فائدة `$hidden`؟**
يمنع ظهور `password` و`code_hash` في أي JSON، حتى لو نُسي استبعادها في مكان ما.

**44. كيف تعمل الـ Migrations؟**
كل ملف يصف تغييرًا في قاعدة البيانات (`up` للإنشاء و`down` للتراجع).
`php artisan migrate` ينفّذ غير المنفَّذ بالترتيب.

**45. ما فائدة `Route Model Binding`؟**
`Route::get('/products/{product}', ...)` مع `Product $product` في الدالة: Laravel
يجلب السجل تلقائيًا أو يعيد 404.

**46. كيف تنظّم الاستعلامات لتجنب N+1؟**
في `ProductController@index` نجلب `favoriteIds` باستعلام واحد، ثم المنتجات
باستعلام واحد، ونضع العلامة في الذاكرة.

**47. ما فائدة `withCount('favorites')`؟**
يعطي `favorites_count` في استعلام واحد ليستخدمه `UserResource` في البروفايل
بدل حساب منفصل.

**48. ما وظيفة `bootstrap/app.php`؟**
تسجيل المسارات، ضبط `throttleApi`، وإجبار مسارات `api/*` على إعادة JSON.

**49. أين تُعرَّف الإعدادات؟**
`config/*.php` تقرأ من `.env`. لا نكتب كلمة مرور قاعدة البيانات داخل الكود،
بل في `.env` غير المرفوع للمستودع.

**50. كيف تنشئ بيانات المنتجات؟**
`php artisan db:seed` يشغّل `ProductSeeder` الذي يستخدم
`Product::updateOrCreate` فلا يكرر البيانات.

**51. ماذا يحدث عند حذف مستخدم؟**
`favorites` و`password_reset_codes` لديها `cascadeOnDelete`، فتُحذف تلقائيًا،
وتوكنات Sanctum تُحذف بـ `morph` cascade في الـ migration.

## خامسًا: أسئلة MySQL

**52. ما الجداول الأساسية؟**
`users`, `products`, `favorites`, `password_reset_codes`، مع
`personal_access_tokens` لتوكنات Sanctum.

**53. كيف تُنفَّذ علاقة many-to-many؟**
جدول وسيط `favorites` بعمودَي `user_id` و`product_id`، وقيد `UNIQUE` يمنع
التكرار، و`foreignId()->constrained()` يفرض سلامة المرجع.

**54. لماذا `DECIMAL(10,2)` للسعر وليس FLOAT؟**
لأن FLOAT يخزن تقريبًا ثنائيًا قد يعطي `79.0000001`؛ `DECIMAL` دقيق للمبالغ.

**55. ما فائدة الفهرس (Index)؟**
يسرّع البحث. فهرسنا `email` (UNIQUE) للدخول، و`category`/`name` للتصفية
والبحث، و`(user_id, product_id)` للمفضلة.

**56. ما معنى `cascadeOnDelete`؟**
عند حذف الأب تُحذف الأبناء تلقائيًا، فلا تبقى صفوف يتيمة.

**57. كيف تُنشئ قاعدة البيانات؟**
```sql
CREATE DATABASE producthub_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```
ثم بيانات الاتصال في `.env`، ثم `php artisan migrate --seed`.

## سادسًا: أسئلة API وJSON

**58. ما هو REST API في مشروعك؟**
واجهة HTTP تُعيد JSON: `GET/POST/DELETE` على مسارات `/api/...`، وكل عملية
تمثل موردًا (مستخدم، منتج، مفضلة).

**59. ما الفرق بين GET وPOST وDELETE هنا؟**
`GET` للقراءة (منتجات، مفضلة، بروفايل)، `POST` للإنشاء (تسجيل، دخول، إضافة
مفضلة، خروج)، `DELETE` للحذف (إزالة من المفضلة).

**60. ما الأكواد التي تستخدمها؟**
`200` نجاح، `201` إنشاء، `401` غير مصادق، `404` غير موجود، `422` خطأ تحقق،
`429` طلبات كثيرة، `500` خطأ خادم.

**61. كيف يقرأ Flutter JSON؟**
`jsonDecode(response.body)` في `ApiClient._send`، ثم
`Product.fromJson(item as Map<String, dynamic>)`.

**62. لماذا تُعيد المنتجات داخل `data`؟**
نمط يسهّل إضافة `meta` (العدد، التصنيفات) أو ترقيم صفحات لاحقًا دون كسر العميل.

**63. كيف ترسل التوكن؟**
ترويسة `Authorization: Bearer <token>` تُبنى في `ApiClient._headers` من
`tokenProvider`.

**64. ما الفرق بين 401 و422؟**
`401` لا يوجد توكن صالح → مسح الجلسة والعودة إلى Login.
`422` البيانات غير صحيحة → عرض رسالة الحقل.

**65. كيف تختبر API بدون التطبيق؟**
بـ `curl` أو Postman؛ الأوامر موجودة في `docs/API_Explanation_AR.md` قسم 7.

## سابعًا: المصادقة وSanctum

**66. ما هو Laravel Sanctum؟**
نظام إصدار توكنات API. عند تسجيل الدخول تُنشأ توكن
(`$user->createToken('mobile-app')->plainTextToken`)، ويُخزَّن في قاعدة البيانات
كـ SHA-256 فقط.

**67. كيف يحمي Sanctum المسارات؟**
Middleware `auth:sanctum` في `routes/api.php`؛ إذا لم يوجد توكن صالح يعيد 401
قبل تنفيذ الكنترولر.

**68. أين يُحفظ التوكن في التطبيق؟**
`SharedPreferences` تحت المفتاح `auth_token` عبر `StorageService.saveSession`.

**69. كيف تحافظ على الجلسة بعد إغلاق التطبيق؟**
عند الإقلاع يقرأ `AuthProvider` التوكن من التخزين، فيصبح `isAuthenticated` صحيحًا
وSplash يوجّه إلى `/main`.

**70. ماذا يحدث عند Logout؟**
`logout()` يرسل `POST /api/logout` (يحذف التوكن الحالي من قاعدة البيانات)، ثم
`clearSession()` يحذف `auth_token` و`auth_user`، ثم يعود المستخدم إلى Login.

**71. كيف تحذف كل جلسات المستخدم عند تغيير كلمة المرور؟**
`$user->tokens()->delete()` داخل `resetPassword` — أي جهاز قديم يُطرد عند أول طلب.

**72. ما فائدة `currentAccessToken()->delete()`؟**
يحذف التوكن المستخدم في هذا الطلب فقط، فلا يُطرد المستخدم من أجهزته الأخرى.

**73. هل كلمة المرور مخزّنة كنص؟**
لا. `casts(): ['password' => 'hashed']` يجعل Laravel يشفّرها BCrypt، و`$hidden`
يمنع ظهورها في JSON.

## ثامنًا: SharedPreferences

**74. لماذا استخدمت SharedPreferences؟**
لحفظ حالة Onboarding، والتوكن، وبيانات المستخدم الكاش — حتى لا يُطلب تسجيل
الدخول في كل فتح للتطبيق.

**75. ما أنواع البيانات المدعومة؟**
`bool`, `int`, `double`, `String`, `List<String>`. لذلك نخزن المستخدم كـ JSON
نصّي: `user.encoded`.

**76. كيف يمنع Onboarding من الظهور مرة أخرى؟**
`completeOnboarding()` يكتب `onboarding_completed = true`، و`SplashScreen` تقرأ
`auth.onboardingCompleted` قبل التوجيه.

**77. هل يُحذف علم Onboarding عند تسجيل الخروج؟**
لا، `clearSession` يحذف التوكن والمستخدم فقط. المتطلب يمنع ظهور Onboarding مرة
أخرى بعد إكماله الأول.

**78. هل SharedPreferences مكان آمن للتوكن؟**
كافٍ لمشروع دراسي. في الإنتاج يُفضَّل `flutter_secure_storage` الذي يستخدم
Android Keystore وiOS Keychain. أذكر هذا كتحسين مستقبلي.

## تاسعًا: OTP واستعادة كلمة المرور

**79. كيف تُولَّد أكواد OTP؟**
`random_int(100000, 999999)` — مولّد آمن تشفيريًا، ستة أرقام.

**80. كيف يُرسل الكود؟**
عبر Laravel Notification:
`$user->notify(new VerificationCodeNotification($code, 15))`، والقناة `mail`.

**81. هل يُخزَّن الكود في قاعدة البيانات؟**
يُخزَّن `Hash::make($code)` فقط. الكود الصريح لا يوجد إلا في الرسالة.

**82. كيف تتحقق من الكود؟**
`Hash::check($code, $reset->code_hash)` مع فحص `expires_at` و`attempts` قبلها.
كل محاولة خاطئة تزيد `attempts`، وبعد 5 محاولات يُرفض الطلب.

**83. ما مدة صلاحية الكود؟**
15 دقيقة (`CODE_TTL_MINUTES = 15`).

**84. كيف يعمل Resend Code؟**
`requestCode` مرة أخرى، لكن الخادم يرفض قبل 60 ثانية بـ `429` مع `retry_after`،
والتطبيق يعرض العدّاد `_secondsLeft` ويمنع الضغط حتى ينتهي.

**85. لماذا يوجد `reset_token` إضافي؟**
لأن التحقق من الكود وحده لا يكفي: لو فُتحت شاشة `reset-password` مباشرة يمكن
تخطي OTP. التوكن دليل على أن التحقق حدث، وهو عشوائي 48 حرفًا، يُقارن بـ
`hash_equals` ويُحذف بعد الاستخدام.

**86. ماذا يحدث بعد إعادة تعيين كلمة المرور؟**
تُحدَّث كلمة المرور، تُحذف كل التوكنات، يُحذف سجل الكود، وتظهر رسالة نجاح ثم
يعود المستخدم إلى Login ويستطيع الدخول بكلمة المرور الجديدة.

**87. كيف تمنع كشف البريد المسجل؟**
`forgot-password` يعيد دائمًا:
«If this email is registered, a verification code has been sent».
ولو لم يوجد المستخدم لا يُنشأ كود ولا تُرسل رسالة.

**88. كيف تختبر OTP بدون بريد حقيقي؟**
`MAIL_MAILER=log` يجعل الرسالة تُكتب في `storage/logs/laravel.log`، أو
`OTP_EXPOSE_IN_RESPONSE=true` محليًا لإرجاع `debug_code`.

## عاشرًا: أسئلة عن الأكواد والملفات

**89. ما وظيفة `lib/services/api_client.dart`؟**
نقطة الاتصال الوحيدة بالشبكة: بناء الرابط، إضافة الترويسات، فك JSON، تحويل كل
خطأ إلى `ApiException` برسالة واضحة.

**90. لماذا لا تستدعي الشاشات `http` مباشرة؟**
لفصل المسؤوليات: تغيير الخادم أو الترويسات يتم في ملف واحد، والشاشات تبقى
قابلة للقراءة والاختبار.

**91. ما وظيفة `AuthScope`؟**
`InheritedNotifier<AuthProvider>` يجعل الحالة متاحة لكل الشجرة ويعيد بناء
المشتركين عند `notifyListeners()`.

**92. ما الفرق بين `AuthScope.of` و`read`؟**
`of` يشترك (إعادة بناء عند التغيير)، `read` للاستخدام داخل الأزرار دون اشتراك.

**93. لماذا `AppTextField` ودجة منفصلة؟**
لتجنّب تكرار تسمية الحقل وحقل الإظهار/الإخفاء سبع مرات في الشاشات.

**94. ما وظيفة `EmptyState`؟**
عرض حالة فراغ أو خطأ موحدة مع أيقونة ورسالة وزر إجراء (Try again / Refresh).

**95. أين تُحدَّث حالة المفضلة بعد إضافتها؟**
بعد نجاح الطلب نستدعي `reload()` في Home/Favorites لإعادة الجلب من الخادم، لأن
MySQL هو المصدر الوحيد للحقيقة.

**96. كيف تعالج خطأ الشبكة في Home؟**
`FutureBuilder` يرى `snapshot.hasError`، ورسالة `ApiException` تظهر في
`EmptyState` مع زر Try again.

**97. كيف تُولّد الأيقونة؟**
`tool/generate_icon.py` (Pillow) يخرج `app_icon.png` و`app_icon_foreground.png`،
ثم `dart run flutter_launcher_icons` يطبّقها حسب إعداد `pubspec.yaml`.

**98. لماذا لا يوجد مجلد `android/` في التسليم؟**
ملفات Gradle مرتبطة بإصدار Flutter المحلي؛ لذلك تُولَّد بأمر واحد:
`flutter create --platforms=android,ios --org com.producthub .`
وهذا موثق في README. الأيقونة تُطبَّق بعد التوليد.

**99. أين اختبارات المشروع؟**
- Dart: `flutter_app/test/models_and_validators_test.dart`.
- Laravel: `laravel_backend/tests/Feature/*.php` و`laravel_backend/tests/Unit/*.php` (22 اختبارًا).

**100. ما أكثر جزء تعلمت منه في المشروع؟**
ربط OTP بخطوتين آمنتين: تخزين الـ hash بدل الكود، ثم توكن إعادة تعيين يُقارن
بزمن ثابت — يوضح الفرق بين «تحقق شكلي» و«تحقق حقيقي».

## حادي عشر: أسئلة عن طريقة عمل المشروع من البداية للنهاية

**101. صِف رحلة طلب واحد من الضغط إلى قاعدة البيانات.**
المستخدم يضغط Login → `LoginScreen._submit` → `AuthProvider.login` →
`ApiClient.post('/login')` مع JSON → Laravel `LoginRequest` يتحقق →
`AuthController@login` يقرأ من `users` ويقارن `Hash::check` → يصدر توكن Sanctum →
Flutter يحفظه في SharedPreferences → `notifyListeners` → الانتقال إلى `/main` →
`HomeScreen` يطلب `GET /api/products` مع `Bearer` → `ProductController@index`
يقرأ من `products` و`favorites` → JSON → `Product.fromJson` → `ListView.builder`.

**102. ماذا يحدث إذا كان التوكن منتهيًا أو محذوفًا؟**
`auth:sanctum` يعيد 401 → `ApiClient` يستدعي `onUnauthorized` →
`AuthProvider` يمسح الجلسة → `MainScreen` يوجّه إلى Login.

**103. كيف تضمن أن Flutter يعرض نفس بيانات MySQL؟**
لا يوجد أي مصدر بديل: لا DummyJSON ولا قائمة محلية. كل شاشة تقرأ من API، والـ
API يقرأ من قاعدة البيانات.

**104. ما الخطوات التي تحتاجها لتشغيل المشروع من الصفر؟**
1) إنشاء `producthub_db`. 2) `composer install` + `.env` + `key:generate`.
3) `php artisan migrate --seed`. 4) `php artisan serve --host=0.0.0.0`.
5) `flutter create ... .` + `flutter pub get` + `dart run flutter_launcher_icons`.
6) `flutter run --dart-define=API_BASE_URL=...`.

**105. كيف تثبت أن المنتجات ليست ثابتة في Flutter؟**
أغيّر صفًا في MySQL (أو أضيف منتجًا)، ثم أعيد فتح Home أو أعمل Pull-to-refresh،
فيظهر التغيير. ولو أطفأت Laravel تظهر حالة الخطأ بدل البيانات.

**106. كيف تعرف أن Logout حذف التوكن فعلًا؟**
أحاول استدعاء `GET /api/user` بنفس التوكن بعد الخروج، فأحصل على 401. وأيضًا
إعادة فتح التطبيق تعطي شاشة Login لا Home.
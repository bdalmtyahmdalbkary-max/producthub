# شرح بنية مشروع Flutter وملفاته

## 1. شجرة المجلدات

```
flutter_app/
├── pubspec.yaml                     الحزم والأصول وإعداد الأيقونة
├── analysis_options.yaml            قواعد فحص الكود (flutter_lints)
├── assets/
│   ├── icon/app_icon.png            الأيقونة الكاملة 1024×1024
│   └── icon/app_icon_foreground.png طبقة المقدمة للأيقونة التكيفية
├── tool/generate_icon.py            سكربت توليد الأيقونة
├── test/models_and_validators_test.dart   اختبارات الوحدة
└── lib/
    ├── main.dart
    ├── app.dart
    ├── config/
    │   ├── app_config.dart
    │   └── app_theme.dart
    ├── models/
    │   ├── user.dart
    │   └── product.dart
    ├── services/
    │   ├── api_client.dart
    │   ├── api_exception.dart
    │   ├── auth_service.dart
    │   ├── product_service.dart
    │   ├── password_reset_service.dart
    │   └── storage_service.dart
    ├── providers/
    │   ├── auth_provider.dart
    │   └── auth_scope.dart
    ├── screens/
    │   ├── splash_screen.dart
    │   ├── onboarding_screen.dart
    │   ├── sign_up_screen.dart
    │   ├── login_screen.dart
    │   ├── forgot_password_screen.dart
    │   ├── verify_code_screen.dart
    │   ├── reset_password_screen.dart
    │   ├── main_screen.dart
    │   ├── home_screen.dart
    │   ├── product_details_screen.dart
    │   ├── favorites_screen.dart
    │   └── profile_screen.dart
    ├── widgets/
    │   ├── app_logo.dart
    │   ├── app_text_field.dart
    │   ├── auth_header.dart
    │   ├── empty_state.dart
    │   ├── primary_button.dart
    │   └── product_card.dart
    └── utils/
        ├── validators.dart
        └── snack.dart
```

## 2. لماذا هذا التنظيم؟

| المجلد | السؤال الذي يجيب عنه | مثال |
|--------|----------------------|------|
| `config` | ما الثابت الذي لا يتغيّر أثناء التشغيل؟ | عنوان API، الثيم |
| `models` | كيف يتحول JSON إلى كائن Dart؟ | `Product.fromJson` |
| `services` | كيف أتحدث مع الخادم أو الذاكرة؟ | `ApiClient.post` |
| `providers` | من يملك الحالة ويخبر الواجهة بالتغيير؟ | `AuthProvider` |
| `screens` | ما الذي يراه المستخدم؟ | `HomeScreen` |
| `widgets` | ما القطعة المتكررة التي أستخدمها في أكثر من شاشة؟ | `ProductCard` |
| `utils` | ما الدالة المساعدة النقية؟ | `Validators.email` |

القاعدة: **الشاشة لا تعرف `http` ولا `SharedPreferences`**. هي تنادي خدمة أو
Provider، وهذا يجعل الاختبار والتعديل أسهل.

## 3. وصف كل ملف

### 3.1 نقطة البداية

**`lib/main.dart`**

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.create();
  runApp(ProductHubApp(storage: storage));
}
```

`ensureInitialized()` ضرورية قبل استخدام Plugins (SharedPreferences) قبل
`runApp`. نُنشئ `StorageService` مرة واحدة ونمرره للتطبيق.

**`lib/app.dart`**

- ينشئ `AuthProvider` مرة واحدة في `initState`.
- يلف الشجرة بـ `AuthScope` (InheritedNotifier) لتصل الحالة لكل الشاشات.
- يعرّف `MaterialApp` والثيم وخمسة مسارات:

| المسار | الشاشة |
|--------|--------|
| `/` | Splash |
| `/login` | Login |
| `/register` | Sign Up |
| `/forgot` | Forgot Password |
| `/main` | Bottom Navigation |

### 3.2 `config/`

**`app_config.dart`** — عنوان الخادم ومدة المهلة:

```dart
static const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000/api',
);
```

`String.fromEnvironment` يُقيَّم وقت البناء، فتغيير العنوان يحتاج `--dart-define`
ولا يحتاج تعديل الكود. `10.0.2.2` هو عنوان جهاز التطوير من داخل محاكي Android.

**`app_theme.dart`** — ثيم Material 3 واحد: لون أساسي بنفسجي `#4F46E5`، حقول
إدخال بحواف دائرية، أزرار بارتفاع 52، SnackBar عائم. وجوده في ملف واحد يضمن
تطابق كل الشاشات.

### 3.3 `models/`

**`product.dart`** — سبعة حقول: `id, name, category, price, description,
imageUrl, stock` + `isFavorite`.

```dart
factory Product.fromJson(Map<String, dynamic> json) {
  return Product(
    id: (json['id'] as num).toInt(),
    price: (json['price'] as num?)?.toDouble() ?? 0,
    isFavorite: json['is_favorite'] as bool? ?? false,
    ...
  );
}
```

نستخدم `as num` لأن JSON يعطي `int` أو `double` حسب القيمة، و`toDouble()` يوحّد
النوع. و`?? 0` يحمي من قيمة `null`.

`copyWith` تُرجع نسخة جديدة عند تغيير `isFavorite` فقط — لأن كائنات النموذج
`final` (immutable).

**`user.dart`** — `id, name, email, memberSince, favoritesCount` مع
`toJson`/`fromJson` و`initials` (تستخدم في دائرة الصورة بالبروفايل).

### 3.4 `services/`

**`api_client.dart`** — قلب الاتصال:

| الدالة | الوظيفة |
|--------|---------|
| `_uri` | يبني الرابط الكامل ويضيف معاملات الاستعلام |
| `_headers` | `Accept`, `Content-Type`, و`Authorization: Bearer` عند وجود توكن |
| `get/post/delete` | اختصارات |
| `_send` | ينفّذ الطلب، يضع مهلة، يحوّل الأخطاء، يفك JSON |

ثلاث نقاط مهمة:

1. `tokenProvider` دالة تُستدعى في كل طلب، فلا نحتاج إعادة إنشاء العميل بعد الدخول.
2. `onUnauthorized` تُستدعى عند `401` → مسح الجلسة.
3. كل استثناء شبكي يتحول إلى `ApiException` برسالة عربية/إنجليزية مفهومة.

**`api_exception.dart`** — يحمل `message`, `statusCode`, `errors` (خريطة حقول
التحقق)، ويوفر `firstErrorFor('email')`.

**`auth_service.dart`** — `register`, `login`, `me`, `logout`. يُرجع `AuthResult`
يحوي `token` و`user`.

**`product_service.dart`** — `fetchProducts({search, category})`,
`fetchProduct(id)`, `fetchFavorites()`, `addFavorite(id)`, `removeFavorite(id)`.

**`password_reset_service.dart`** — `requestCode(email)` (يرجع ثواني الانتظار)،
`verifyCode(...)` (يرجع `reset_token`)، `resetPassword(...)`.

**`storage_service.dart`** — الغلاف الوحيد حول SharedPreferences:

```dart
static const String _kOnboarding = 'onboarding_completed';
static const String _kToken = 'auth_token';
static const String _kUser = 'auth_user';
```

| الدالة | التخزين |
|--------|---------|
| `onboardingCompleted` / `completeOnboarding` | `bool` |
| `token` | `String` |
| `cachedUser` / `saveUser` | JSON نص |
| `saveSession` | التوكن + المستخدم معًا |
| `clearSession` | حذف المفتاحين (Logout أو 401) |

### 3.5 `providers/`

**`auth_provider.dart`** — `ChangeNotifier` يملك:

- `_token`, `_user`, `_busy`
- `isAuthenticated` → هل يوجد توكن
- `onboardingCompleted` → من التخزين
- `register`, `login`, `logout`, `refreshProfile`
- `_handleUnauthorized` → يمسح الجلسة عند 401

عند `login` ننفّذ بالترتيب: طلب API → حفظ في SharedPreferences → تحديث الذاكرة →
`notifyListeners()`.

**`auth_scope.dart`** — `InheritedNotifier<AuthProvider>`:

- `AuthScope.of(context)` يشترك في التغييرات (يعيد البناء).
- `AuthScope.read(context)` للاستخدام داخل الأزرار بدون اشتراك.

### 3.6 `screens/`

| الملف | النوع | المسؤولية |
|-------|-------|-----------|
| `splash_screen.dart` | Stateful | شعار + انتظار 1.6s + قرار المسار |
| `onboarding_screen.dart` | Stateful | `PageView` 3 صفحات + دوائر التقدم + Get Started |
| `sign_up_screen.dart` | Stateful | `Form` + 4 حقول + إنشاء حساب |
| `login_screen.dart` | Stateful | بريد/كلمة مرور + رابط نسيت كلمة المرور + رابط إنشاء حساب |
| `forgot_password_screen.dart` | Stateful | إدخال البريد وإرسال الطلب |
| `verify_code_screen.dart` | Stateful | 6 أرقام + عدّاد 60 ثانية + Resend |
| `reset_password_screen.dart` | Stateful | كلمة مرور جديدة + تأكيد + رسالة نجاح |
| `main_screen.dart` | Stateful | `NavigationBar` + `IndexedStack` |
| `home_screen.dart` | Stateful | `FutureBuilder` + `ListView.builder` + بحث |
| `product_details_screen.dart` | Stateful | صورة كبيرة + السعر + الوصف + المفضلة |
| `favorites_screen.dart` | Stateful | قائمة المفضلة القادمة من API |
| `profile_screen.dart` | Stateless | بيانات المستخدم + Logout |

**مثال على تدفق Splash:**

```dart
Future<void> _bootstrap() async {
  final auth = AuthScope.read(context);
  await Future<void>.delayed(const Duration(milliseconds: 1600));
  if (!auth.onboardingCompleted) {
    navigator.pushReplacement(MaterialPageRoute(builder: (_) => const OnboardingScreen()));
  } else {
    navigator.pushReplacementNamed(auth.hasSession ? '/main' : '/login');
  }
}
```

`pushReplacement` تمنع الرجوع إلى Splash بزر Back.

**مثال على Home:**

```dart
FutureBuilder<List<Product>>(
  future: _future,
  builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) return CircularProgressIndicator();
    if (snapshot.hasError) return EmptyState(...);
    final products = snapshot.data ?? [];
    if (products.isEmpty) return EmptyState(...);
    return ListView.builder(...);
  },
)
```

هذه الحالات الأربع (تحميل/خطأ/فراغ/بيانات) هي ما يطلبه ملف المتطلبات نصًا.

### 3.7 `widgets/`

| الودجة | تُستخدم في | الفائدة |
|--------|-----------|---------|
| `AppLogo` | Splash, Onboarding, Login, Profile | شعار واحد بتدرج لوني |
| `AppTextField` | كل النماذج | تسمية + أيقونة + إظهار/إخفاء كلمة المرور |
| `PrimaryButton` | كل النماذج | زر مع مؤشر تحميل داخلي |
| `AuthHeader` | شاشات الدخول | عنوان + وصف موحّد |
| `EmptyState` | Home, Favorites | حالة فراغ/خطأ + زر إجراء |
| `ProductCard` | Home, Favorites | `Card` + `ListTile` + صورة + قلب |
| `ProductImage` | Card, Details | صورة شبكية مع بديل عند الفشل |

## 4. المكتبات ولماذا

| الحزمة | الاستخدام | البديل المرفوض |
|--------|-----------|----------------|
| `http` | كل طلبات REST | dio (غير مطلوب وأثقل) |
| `shared_preferences` | Onboarding + Token + المستخدم | تخزين في متغيرات فقط (يضيع عند الإغلاق) |
| `flutter_launcher_icons` | توليد أيقونة Android/iOS | أيقونة افتراضية (ممنوعة في المتطلبات) |
| `cupertino_icons` | أيقونات مساندة | — |

لا توجد حزمة إدارة حالة خارجية: `ChangeNotifier` + `InheritedNotifier` مدمجان في
Flutter، وهذا يتماشى مع «لا تعقيدات غير ضرورية».

## 5. إدارة الحالة بالتفصيل

```
المستخدم يضغط Login
        ↓
LoginScreen._submit()
        ↓
AuthScope.read(context).login(...)
        ↓
AuthService.login() → ApiClient.post('/login')
        ↓
Laravel يرد { token, user }
        ↓
StorageService.saveSession(token, user)   ← SharedPreferences
        ↓
_token = token; _user = user; notifyListeners()
        ↓
AuthScope يعيد بناء كل من يستخدم AuthScope.of
        ↓
Navigator.pushNamedAndRemoveUntil('/main')
```

## 6. توليد مجلدات Android/iOS

المشروع يحتوي `lib/` و`assets/` و`pubspec.yaml` فقط. لتوليد ملفات البناء:

```bash
cd flutter_app
flutter create --platforms=android,ios --org com.producthub .
```

Flutter يحتفظ بملفاتك الموجودة ويضيف `android/` و`ios/`. هذا مقصود: ملفات
Gradle/Xcode مرتبطة بإصدار Flutter المثبّت على جهازك، وتوريثها من إصدار آخر
يسبب أخطاء بناء.

## 7. الأيقونة

```bash
python3 tool/generate_icon.py     # يولّد assets/icon/*.png
dart run flutter_launcher_icons   # يطبّقها على android/ios
```

إعداد `pubspec.yaml` يستخدم أيقونة تكيفية:

```yaml
flutter_launcher_icons:
  android: "launcher_icon"
  ios: true
  image_path: "assets/icon/app_icon.png"
  adaptive_icon_background: "#1E1B4B"
  adaptive_icon_foreground: "assets/icon/app_icon_foreground.png"
```

## 8. اختبارات Flutter

```bash
flutter analyze
flutter test
```

`test/models_and_validators_test.dart` يتحقق من:

- كل قواعد `Validators`.
- تحويل JSON إلى `Product` و`User`.
- `copyWith` وحساب السعر والـ initials.
- حالات المخزون (متوفر/غير متوفر).
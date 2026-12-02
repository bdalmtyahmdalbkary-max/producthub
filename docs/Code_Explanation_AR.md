# شرح الأكواد المهمة سطرًا بسطر

هذا الملف يشرح الأجزاء التي يسأل عنها الدكتور عادةً، ويبيّن **لماذا** كُتب السطر
بهذه الطريقة، وليس فقط **ماذا يفعل**.

---

## 1. `lib/main.dart`

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.create();
  runApp(ProductHubApp(storage: storage));
}
```

| السطر | الشرح |
|-------|-------|
| `Future<void> main() async` | دالة البداية أصبحت `Future` لأننا ننتظر قراءة التخزين قبل عرض الواجهة؛ بدون `async` لا يمكن استخدام `await` |
| `ensureInitialized()` | يهيّئ قناة الاتصال مع الطبقة الأصلية (Android/iOS). إلزامي قبل أي Plugin مثل SharedPreferences |
| `StorageService.create()` | يفتح SharedPreferences مرة واحدة ويحوّله إلى كائن بسيط نستخدمه لاحقًا |
| `runApp(...)` | يبدأ شجرة الودجات مع تمرير التخزين، فيصبح متاحًا لكل الشاشات |

**سؤال متوقع:** لماذا لا نقرأ SharedPreferences داخل `SplashScreen`؟
**الجواب:** لأن `main` هو المكان الوحيد المضمون تنفيذه قبل أي شاشة؛ قراءتها هناك
تمنع «وميض» شاشة خاطئة قبل معرفة حالة الدخول.

---

## 2. `lib/services/api_client.dart`

### بناء الرابط

```dart
Uri _uri(String path, [Map<String, String>? query]) {
  final base = Uri.parse(AppConfig.apiBaseUrl);
  final normalized = path.startsWith('/') ? path.substring(1) : path;
  return base.replace(
    path: '${base.path}/$normalized'.replaceAll('//', '/'),
    queryParameters: query,
  );
}
```

- `Uri.parse` يحلل العنوان إلى مكوّنات (scheme, host, port, path).
- إزالة `/` الأولى من `path` تمنع `//` المزدوجة.
- `base.replace(path: ...)` يحافظ على الـ host والمنفذ ويستبدل المسار فقط.
- `queryParameters` تُشفَّر تلقائيًا (المسافات تصبح `%20`).

### الترويسات

```dart
Map<String, String> get _headers {
  final token = tokenProvider?.call();
  return {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };
}
```

- `tokenProvider` **دالة** لا قيمة: لذلك إذا تغيّر التوكن بعد الدخول، الطلب التالي
  يستخدم التوكن الجديد دون إعادة إنشاء `ApiClient`.
- `if (...)` داخل خريطة = إضافة المفتاح فقط عند تحقق الشرط (ميزة Dart Collections).

### تنفيذ الطلب ومعالجة الأخطاء

```dart
try {
  response = await request().timeout(AppConfig.requestTimeout);
} on SocketException {
  throw ApiException(message: 'No internet connection...');
} on TimeoutException {
  throw ApiException(message: 'The server took too long...');
} on http.ClientException {
  throw ApiException(message: 'Could not reach the server...');
}
```

- `SocketException` = لا يوجد شبكة أصلًا.
- `TimeoutException` = الشبكة موجودة لكن الخادم لم يرد خلال 20 ثانية.
- `ClientException` = العنوان خطأ أو Laravel غير مشغّل.
- كل حالة تعطي رسالة مختلفة، وهذا مطلب «معالجة أخطاء الشبكة».

```dart
if (response.statusCode == 401) {
  onUnauthorized?.call();
}
```

عند `401` نُخطر `AuthProvider` ليمسح الجلسة ويعيد المستخدم إلى Login — لا نتركه
في شاشة تعرض خطأ متكررًا.

---

## 3. `lib/services/storage_service.dart`

```dart
static const String _kOnboarding = 'onboarding_completed';
static const String _kToken = 'auth_token';
static const String _kUser = 'auth_user';
```

- `static const` = مفاتيح ثابتة لا تتغير، وتُعرَّف في مكان واحد فقط.
- البادئة `_k` اصطلاح Dart لمفتاح ثابت خاص.

```dart
Future<void> saveSession({required String token, required User user}) async {
  await _prefs.setString(_kToken, token);
  await _prefs.setString(_kUser, user.encoded);
}
```

- `required` تجبر المستدعي على تمرير القيمتين.
- `user.encoded` = `jsonEncode(user.toJson())` فتُحفظ كائنات كاملة كنص JSON.
- `await` على كل كتابة لضمان ترتيب الحفظ قبل تحديث الواجهة.

```dart
Future<void> clearSession() async {
  await _prefs.remove(_kToken);
  await _prefs.remove(_kUser);
}
```

نحذف المفتاحين فقط، ونُبقي `onboarding_completed` — لأن المتطلب يقول إن
Onboarding لا يظهر مرة أخرى حتى بعد تسجيل الخروج.

---

## 4. `lib/providers/auth_provider.dart`

```dart
AuthProvider({required StorageService storage}) : _storage = storage {
  _api = ApiClient()
    ..tokenProvider = (() => _storage.token)
    ..onUnauthorized = _handleUnauthorized;

  authService = AuthService(_api);
  productService = ProductService(_api);
  passwordResetService = PasswordResetService(_api);

  _token = _storage.token;
  _user = _storage.cachedUser;
}
```

| الجزء | السبب |
|-------|-------|
| `..` (cascade) | ينفّذ عدة تعيينات على نفس الكائن دون تكرار اسمه |
| `() => _storage.token` | دالة تُقرأ عند كل طلب، فتعكس أحدث توكن |
| `_token = _storage.token` | استرجاع الجلسة عند فتح التطبيق (المتطلب: حفظ حالة الدخول) |
| ثلاث خدمات بمشاركة `_api` واحدة | التوكن والترويسات معرّفة في مكان واحد |

```dart
Future<void> login({required String email, required String password}) async {
  final result = await authService.login(email: email, password: password);

  await _storage.saveSession(token: result.token, user: result.user);
  _token = result.token;
  _user = result.user;
  notifyListeners();
}
```

الترتيب مقصود: **الخادم أولًا، ثم التخزين، ثم الذاكرة، ثم إشعار الواجهة**. لو
فشل الخادم لا يُحفظ أي شيء، فلا توجد جلسة وهمية.

```dart
Future<void> logout() async {
  setBusy(true);
  try {
    if (isAuthenticated) await authService.logout();
  } on ApiException {
    // Even if the network call fails the local session must be cleared.
  } finally {
    await _clearLocalSession();
    setBusy(false);
  }
}
```

- `finally` يضمن مسح الجلسة المحلية حتى لو فشل `POST /api/logout` (مثلًا لا إنترنت).
- هذا يطابق المتطلب: حذف Token وبيانات الدخول ثم العودة إلى Login.

---

## 5. `lib/screens/splash_screen.dart`

```dart
@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
}
```

- لا يمكن استخدام `Navigator` داخل `initState` مباشرة لأن الشجرة لم تُبنَ بعد.
- `addPostFrameCallback` يؤجل التنفيذ إلى بعد أول إطار رسم.

```dart
await Future<void>.delayed(const Duration(milliseconds: 1600));
if (!mounted) return;
_route(auth);
```

- `mounted` تمنع استخدام `context` بعد تدمير الشاشة (خطأ شائع في Flutter).
- 1.6 ثانية كافية لعرض الشعار دون إبطاء التجربة.

---

## 6. `lib/screens/onboarding_screen.dart`

```dart
final PageController _controller = PageController();
int _page = 0;
```

- `PageController` يتحكم في `PageView` (السحب بين الصفحات).
- `_page` يحدد الصفحة الحالية لرسم نقاط التقدم.

```dart
onPageChanged: (index) => setState(() => _page = index),
```

`setState` ضرورية: أي تغيير في متغير يؤثر على الواجهة يجب أن يمر بها.

```dart
Future<void> _finish() async {
  await AuthScope.read(context).completeOnboarding();
  if (!mounted) return;
  Navigator.of(context).pushReplacementNamed('/login');
}
```

- `completeOnboarding` يكتب `onboarding_completed = true` في SharedPreferences.
- `pushReplacementNamed` يستبدل الصفحة، فلا يمكن الرجوع إليها بزر Back.

---

## 7. `lib/screens/home_screen.dart`

```dart
late Future<List<Product>> _future;

@override
void initState() {
  super.initState();
  _future = _load();
}

Future<List<Product>> _load() {
  final auth = AuthScope.read(context);
  return auth.productService.fetchProducts(search: _searchController.text);
}
```

- `_future` من نوع `Future` لأن `FutureBuilder` يحتاج الـ Future نفسه لا نتيجته.
- `late` لأننا لا نستطيع تعيينه قبل `initState`.
- **مهم:** لا نستخدم `await` هنا؛ نُعيد الـ Future ليتولى `FutureBuilder` إدارة
  حالات التحميل والخطأ.

```dart
if (snapshot.connectionState == ConnectionState.waiting) {
  return const Center(child: CircularProgressIndicator());
}
if (snapshot.hasError) {
  return EmptyState(icon: Icons.cloud_off_outlined, title: 'Something went wrong', ...);
}
final products = snapshot.data ?? const <Product>[];
if (products.isEmpty) { ... }
return ListView.builder(...);
```

الحالات الأربع بالترتيب: تحميل → خطأ → فراغ → بيانات. هذا الترتيب مهم: نفحص
الخطأ قبل القراءة من `snapshot.data` التي قد تكون `null`.

```dart
ListView.builder(
  itemCount: products.length + 1,
  itemBuilder: (context, index) {
    if (index == 0) return Text('${products.length} products available');
    final product = products[index - 1];
    return ProductCard(product: product, ...);
  },
)
```

- `ListView.builder` يبني العنصر عند الحاجة فقط (كفاءة الذاكرة).
- `+ 1` لأن العنصر الأول عنوان، و`index - 1` لإرجاع الفهرسة للمنتجات.
- لا نستخدم `Column` مع `map` لأن ذلك يبني كل العناصر مرة واحدة.

```dart
Future<void> _toggleFavorite(Product product) async {
  final service = AuthScope.read(context).productService;
  if (product.isFavorite) {
    await service.removeFavorite(product.id);
  } else {
    await service.addFavorite(product.id);
  }
  reload();
}
```

بعد نجاح الطلب نعيد تحميل القائمة من الخادم بدل تعديل القائمة محليًا — لأن
المصدر الوحيد للحقيقة هو MySQL.

---

## 8. `lib/widgets/product_card.dart`

```dart
Card(
  margin: const EdgeInsets.only(bottom: 14),
  elevation: 0,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(18),
    side: const BorderSide(color: Color(0xFFE9EEF5)),
  ),
  child: ListTile(
    leading: ... ProductImage(url: product.imageUrl) ...,
    title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Row(children: [Text(product.formattedPrice), Text(product.category)]),
    trailing: IconButton(icon: Icon(product.isFavorite ? Icons.favorite : Icons.favorite_border)),
    onTap: () => Navigator.of(context).push(...),
  ),
)
```

| العنصر | السبب |
|--------|-------|
| `Card` + `ListTile` | مطلوب نصًا في ملف المتطلبات |
| `elevation: 0` + `BorderSide` | شكل أنظف من الظل الافتراضي |
| `maxLines: 1` + `ellipsis` | يمنع تشويه الصف عند اسم طويل |
| `onTap` | الانتقال إلى صفحة التفاصيل |
| `trailing` | زر المفضلة المستقل عن النقر على الصف |

---

## 9. `lib/screens/verify_code_screen.dart`

```dart
late int _secondsLeft = widget.resendAfterSeconds;
Timer? _timer;

void _startCountdown() {
  _timer?.cancel();
  if (_secondsLeft <= 0) return;

  _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
    if (!mounted) { timer.cancel(); return; }
    setState(() => _secondsLeft--);
    if (_secondsLeft <= 0) timer.cancel();
  });
}
```

- `Timer.periodic` يقلل العدّاد كل ثانية.
- `_timer?.cancel()` يمنع وجود مؤقتين يعملان معًا.
- `if (!mounted)` يوقف المؤقت إذا أُغلقت الشاشة (تفادي تسريب الذاكرة).

```dart
@override
void dispose() {
  _timer?.cancel();
  _codeController.dispose();
  super.dispose();
}
```

`dispose` إلزامية لتحرير المؤقت ووحدة التحكم بالنص.

```dart
inputFormatters: [FilteringTextInputFormatter.digitsOnly],
```

تمنع إدخال حروف في حقل الكود قبل وصول القيمة إلى `validator`.

---

## 10. `lib/screens/reset_password_screen.dart`

```dart
await AuthScope.read(context).passwordResetService.resetPassword(
  email: widget.email,
  resetToken: widget.resetToken,
  password: _passwordController.text,
  passwordConfirmation: _confirmController.text,
);
```

- `widget.email` و`widget.resetToken` وصلا من الشاشة السابقة عبر الـ constructor.
- `resetToken` هو ما أرجعه `verify-code`؛ بدونه يرفض Laravel الطلب — لذلك
  لا يمكن تخطي خطوة OTP.

---

## 11. `lib/screens/profile_screen.dart`

```dart
final confirmed = await showDialog<bool>(...);
if (confirmed != true) return;
await AuthScope.read(context).logout();
if (!context.mounted) return;
Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
```

- `showDialog<bool>` يعيد `true`/`false` حسب زر المستخدم.
- `confirmed != true` يعالج أيضًا الإغلاق بالضغط خارج النافذة (`null`).
- `context.mounted` بعد `await` ضرورية قبل استخدام `context`.
- `pushNamedAndRemoveUntil(..., (route) => false)` يمسح كل الصفحات السابقة.

---

## 12. Laravel — `app/Http/Controllers/Api/AuthController.php`

```php
public function register(RegisterRequest $request): JsonResponse
{
    $data = $request->validated();

    $user = User::create([
        'name' => $data['name'],
        'email' => strtolower($data['email']),
        'password' => $data['password'],
    ]);

    $token = $user->createToken('mobile-app')->plainTextToken;

    return response()->json([...], 201);
}
```

| السطر | الشرح |
|-------|-------|
| `RegisterRequest $request` | Laravel ينفّذ قواعد التحقق **قبل** دخول الدالة؛ إن فشلت يعيد 422 تلقائيًا |
| `$request->validated()` | يعيد الحقول المتحقق منها فقط، فلا يمكن حقن `is_admin` مثلًا |
| `strtolower()` | توحيد البريد لمنع تسجيل نفس الشخص بحروف مختلفة |
| `createToken(...)->plainTextToken` | Sanctum يخزن SHA-256 فقط، والنص الصريح يظهر مرة واحدة للعميل |
| `201` | كود HTTP الصحيح للإنشاء |

```php
if (! $user || ! Hash::check($data['password'], $user->password)) {
    throw ValidationException::withMessages([
        'email' => ['The provided credentials are incorrect.'],
    ]);
}
```

- `Hash::check` يقارن النص بالـ hash، ولا يمكن عكس الـ hash.
- رسالة واحدة للحالتين تمنع معرفة البريد المسجل من عدمه.
- `ValidationException` تعيد `422` بنفس بنية أخطاء التحقق، فيتعامل معها Flutter
  بنفس الكود دون حالة خاصة.

---

## 13. Laravel — `PasswordResetController`

```php
$latest = PasswordResetCode::where('email', $email)->latest('id')->first();

if ($latest && $latest->created_at->diffInSeconds(now()) < self::RESEND_COOLDOWN_SECONDS) {
    $wait = self::RESEND_COOLDOWN_SECONDS - $latest->created_at->diffInSeconds(now());
    return response()->json([...], 429);
}
```

- نمنع إغراق بريد المستخدم (Spam) ومنع استهلاك الخدمة.
- `429 Too Many Requests` هو الكود القياسي، وFlutter يقرأ `retry_after`.

```php
$code = (string) random_int(100000, 999999);

$reset = PasswordResetCode::create([
    'user_id' => $user->id,
    'email' => $email,
    'code_hash' => Hash::make($code),
    'attempts' => 0,
    'expires_at' => now()->addMinutes(self::CODE_TTL_MINUTES),
]);

$user->notify(new VerificationCodeNotification($code, self::CODE_TTL_MINUTES));
```

- `random_int` مولّد آمن تشفيريًا (بخلاف `rand`).
- الكود يُخزَّن كـ hash فقط؛ النص الصريح يذهب إلى البريد.
- يُرسل عبر Notification، وهذا ما ينص عليه المتطلب.

```php
if (! Hash::check($code, $reset->code_hash)) {
    $reset->increment('attempts');
    throw ValidationException::withMessages(['code' => ['The verification code is incorrect.']]);
}
```

زيادة المحاولات قبل رمي الخطأ تمنع تخمين 6 أرقام بمحاولات لا نهائية.

```php
$plainToken = Str::random(48);

$reset->forceFill([
    'verified_at' => now(),
    'reset_token_hash' => hash('sha256', $plainToken),
    'attempts' => 0,
])->save();
```

- `Str::random(48)` = 48 حرفًا عشوائيًا، احتمالية تخمينه معدومة عمليًا.
- نخزن `sha256` فقط، مثل تعاملنا مع كلمة المرور.

```php
if (! $reset || $reset->isExpired() ||
    ! hash_equals((string) $reset->reset_token_hash, hash('sha256', $data['reset_token']))) {
    throw ValidationException::withMessages(['reset_token' => ['This reset session is invalid...']]);
}
```

`hash_equals` مقارنة بزمن ثابت، تمنع **Timing Attack** (استنتاج التوكن من فرق زمن
المقارنة).

```php
DB::transaction(function () use ($reset, $data, $email) {
    $user = User::where('email', $email)->firstOrFail();
    $user->forceFill(['password' => $data['password']])->save();
    $user->tokens()->delete();
    PasswordResetCode::where('email', $email)->delete();
});
```

- `DB::transaction` تضمن أن كل الخطوات تنجح معًا أو تُلغى معًا.
- `tokens()->delete()` تُبطل أي جهاز مسجّل دخول — إجراء أمني قياسي بعد تغيير
  كلمة المرور.
- `forceFill` ضرورية لأن `password` ليست في `$fillable` عند التحديث المباشر.

---

## 14. Laravel — `ProductController@index`

```php
$favoriteIds = $request->user()->favorites()->pluck('products.id')->all();

$products = Product::query()
    ->search($request->query('search'))
    ->when($request->query('category'), fn ($query, $category) => $query->where('category', $category))
    ->orderBy('name')
    ->get()
    ->each(fn (Product $product) => $product->is_favorite = in_array($product->id, $favoriteIds, true));
```

- استعلام واحد للمفضلة + استعلام واحد للمنتجات = **تجنّب مشكلة N+1**.
- `when()` تطبق الشرط فقط إذا كانت القيمة موجودة.
- `each` تعدّل كل منتج في الذاكرة قبل تحويله إلى JSON.

```php
return response()->json([
    'data' => ProductResource::collection($products),
    'meta' => ['total' => $products->count(), 'categories' => ...],
]);
```

`data` + `meta` = نمط شائع يسهّل إضافة ترقيم صفحات لاحقًا دون كسر العميل.

---

## 15. Laravel — `bootstrap/app.php`

```php
->withExceptions(function (Exceptions $exceptions) {
    $exceptions->shouldRenderJsonWhen(
        fn ($request, $e) => $request->is('api/*') || $request->expectsJson()
    );
})
```

بدون هذا السطر، أي خطأ 404 أو 500 قد يعود صفحة HTML، فيفشل `jsonDecode` في
Flutter. السطر يضمن أن كل مسار يبدأ بـ `api/` يعيد JSON دائمًا.

---

## 16. الاختبارات (أمثلة)

### Dart

```dart
test('password requires 8+ characters with letters and numbers', () {
  expect(Validators.password('short1'), isNotNull);
  expect(Validators.password('onlyletters'), isNotNull);
  expect(Validators.password('12345678'), isNotNull);
  expect(Validators.password('Password123'), isNull);
});
```

`isNotNull` = يوجد رسالة خطأ (أي القيمة مرفوضة)، و`isNull` = القيمة مقبولة.

### PHPUnit

```php
public function test_login_fails_with_wrong_password(): void
{
    User::factory()->create(['email' => 'student@example.com', 'password' => 'Password123']);

    $this->postJson('/api/login', [
        'email' => 'student@example.com',
        'password' => 'WrongPass1',
    ])->assertStatus(422)->assertJsonValidationErrors('email');
}
```

- `User::factory()` ينشئ مستخدمًا عشوائيًا (الـ cast يشفّر كلمة المرور).
- `postJson` يرسل `Accept: application/json`.
- `assertJsonValidationErrors('email')` يتحقق من وجود الخطأ على الحقل الصحيح،
  وليس فقط من كود الحالة.

---

## 17. أسئلة «لماذا» الشائعة

| السؤال | الجواب المختصر |
|--------|----------------|
| لماذا `ChangeNotifier` وليس Provider/Bloc؟ | مدمج في Flutter، لا حزمة إضافية، كافٍ لحجم المشروع، وسهل الشرح |
| لماذا SharedPreferences وليس قاعدة بيانات محلية؟ | المتطلب نص عليه، والبيانات الحساسة الحقيقية تبقى على الخادم |
| هل حفظ التوكن في SharedPreferences آمن؟ | للنسخة الدراسية نعم؛ في الإنتاج يُفضَّل `flutter_secure_storage` (Keystore/Keychain) |
| لماذا لا نضع قائمة المنتجات في Flutter؟ | ممنوع نصًا في المتطلبات؛ المصدر الوحيد هو MySQL |
| لماذا `FutureBuilder`؟ | يعالج التحميل/الخطأ/البيانات بشكل تصريحي مع `Future` |
| لماذا `IndexedStack` في Bottom Navigation؟ | يحافظ على حالة كل صفحة عند التبديل بدل إعادة بنائها |
| لماذا نحذف كل التوكنات عند تغيير كلمة المرور؟ | إذا سُرقت الجلسة القديمة تصبح بلا قيمة |
| لماذا `DECIMAL` للسعر؟ | `FLOAT` يسبب أخطاء تقريب في العملة |
| لماذا جدول `favorites` منفصل؟ | علاقة many-to-many حقيقية، وقيد فريد يمنع التكرار |
| لماذا `reset_token` بعد OTP؟ | يمنع استدعاء `reset-password` مباشرة بتخطي التحقق |
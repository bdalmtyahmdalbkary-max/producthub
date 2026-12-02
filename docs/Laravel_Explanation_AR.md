# شرح مشروع Laravel وملفاته

## 1. شجرة المجلدات

```
laravel_backend/
├── artisan                         أوامر Laravel
├── composer.json                   الحزم (laravel/framework, sanctum)
├── .env.example                    قالب الإعدادات
├── bootstrap/app.php               تسجيل المسارات والمعالجة
├── bootstrap/providers.php         مقدمو الخدمة
├── config/
│   ├── app.php  auth.php  sanctum.php
│   ├── database.php  mail.php
│   ├── cache.php  filesystems.php  logging.php  session.php
├── public/index.php                نقطة دخول HTTP
├── routes/
│   ├── api.php                     كل مسارات /api
│   ├── web.php                     صفحة فحص بسيطة
│   └── console.php                 أوامر Artisan
├── app/
│   ├── Models/                     User, Product, PasswordResetCode
│   ├── Http/
│   │   ├── Controllers/Api/        Auth, PasswordReset, Product, Favorite
│   │   ├── Requests/Api/           5 Form Requests
│   │   └── Resources/              UserResource, ProductResource
│   ├── Notifications/              VerificationCodeNotification
│   └── Providers/                  AppServiceProvider
├── database/
│   ├── migrations/                 7 ملفات هجرة
│   ├── seeders/                    ProductSeeder, DatabaseSeeder
│   └── factories/                  UserFactory, ProductFactory
├── tests/                          Feature (3 ملفات) + Unit (ملف) = 22 اختبارًا
└── phpunit.xml                     إعداد الاختبارات (SQLite بالذاكرة)
```

## 2. الإقلاع والمسارات

**`bootstrap/app.php`**

```php
return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware) {
        $middleware->throttleApi('60,1');
    })
    ->withExceptions(function (Exceptions $exceptions) {
        $exceptions->shouldRenderJsonWhen(
            fn ($request, $e) => $request->is('api/*') || $request->expectsJson()
        );
    })->create();
```

- `api:` يسجّل `routes/api.php` تلقائيًا تحت البادئة `/api` مع مجموعة
  middleware تسمى `api`.
- `throttleApi('60,1')` يحد الطلبات لكل مستخدم.
- `shouldRenderJsonWhen` يضمن أن أي خطأ (حتى 404) يعود JSON وليس صفحة HTML،
  وهذا مهم لتطبيق موبايل يقرأ JSON دائمًا.

**`routes/api.php`**

```php
Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1');

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/user', [AuthController::class, 'user']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/products', [ProductController::class, 'index']);
    Route::get('/products/{product}', [ProductController::class, 'show']);
    Route::get('/favorites', [FavoriteController::class, 'index']);
    Route::post('/favorites/{product}', [FavoriteController::class, 'store']);
    Route::delete('/favorites/{product}', [FavoriteController::class, 'destroy']);
});
```

`{product}` = **Route Model Binding**: Laravel يقرأ `id` من الرابط ويجلب
`Product` تلقائيًا، وإن لم يجده يعيد `404` قبل دخول الكنترولر.

## 3. النماذج (Models)

### `app/Models/User.php`

```php
class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = ['name', 'email', 'password'];
    protected $hidden = ['password', 'remember_token'];

    protected function casts(): array
    {
        return ['password' => 'hashed', 'email_verified_at' => 'datetime'];
    }
}
```

| العنصر | الدور |
|--------|-------|
| `HasApiTokens` | يوفر `createToken()` و`tokens()` من Sanctum |
| `Notifiable` | يوفر `notify()` لإرسال Notification |
| `$fillable` | الحقول المسموح تعبئتها جماعيًا |
| `$hidden` | يمنع ظهور كلمة المرور في أي JSON |
| `'password' => 'hashed'` | يشفّر كلمة المرور تلقائيًا عند الحفظ — لذلك `User::create` و`$user->password = ...` يخزنان Hash |

العلاقات:

```php
public function favorites(): BelongsToMany
{
    return $this->belongsToMany(Product::class, 'favorites')->withTimestamps();
}
```

### `app/Models/Product.php`

- `casts`: `price` → float، `stock` → int.
- `scopeSearch($query, $term)` — بحث في الاسم والوصف والتصنيف:

```php
public function scopeSearch(Builder $query, ?string $term): Builder
{
    if (! $term) return $query;

    return $query->where(function (Builder $q) use ($term) {
        $q->where('name', 'like', "%{$term}%")
          ->orWhere('description', 'like', "%{$term}%")
          ->orWhere('category', 'like', "%{$term}%");
    });
}
```

`where(function ...)` يضع الأقواس حول شروط `OR` حتى لا تلغي شرط التصنيف.

### `app/Models/PasswordResetCode.php`

- `$hidden = ['code_hash', 'reset_token_hash']` — لا تُعاد أبدًا في JSON.
- `isExpired()` و`isVerified()` دوال صغيرة بسيطة القراءة.

## 4. الكنترولرات

### `AuthController`

| الدالة | المنطق |
|--------|--------|
| `register` | `RegisterRequest` يتحقق → `User::create` → `createToken` → `201` |
| `login` | `User::where('email', ...)` → `Hash::check` → `createToken` |
| `user` | `$request->user()->loadCount('favorites')` |
| `logout` | `$request->user()->currentAccessToken()->delete()` |

```php
if (! $user || ! Hash::check($data['password'], $user->password)) {
    throw ValidationException::withMessages([
        'email' => ['The provided credentials are incorrect.'],
    ]);
}
```

`ValidationException` يعيد `422` بنفس شكل أخطاء Laravel، فيتعامل معه Flutter
بنفس الكود.

### `PasswordResetController`

| الدالة | المنطق |
|--------|--------|
| `forgotPassword` | يجد المستخدم → يتحقق من مهلة 60 ثانية → يولّد `random_int(100000, 999999)` → `Hash::make` → `Notification::send` |
| `verifyCode` | يقرأ آخر كود → يتحقق من الانتهاء والمحاولات → `Hash::check` → يولّد `Str::random(48)` ويخزّن `hash('sha256', ...)` |
| `resetPassword` | يتحقق من `reset_token` بـ `hash_equals` → `DB::transaction` → تحديث كلمة المرور → `$user->tokens()->delete()` |

ثلاث طبقات حماية في عملية واحدة:

1. **الكود** لا يُخزَّن نصًا بل BCrypt.
2. **المهلة**: 15 دقيقة، **المحاولات**: 5 كحد أقصى.
3. **`reset_token`** توكن عشوائي 48 حرفًا، يُقارن بـ `hash_equals` (مقارنة
   مقاومة لهجمات التوقيت) — بدون هذا التوكن لا يمكن إكمال إعادة التعيين، فلا
   طريقة لتجاوز خطوة OTP.

### `ProductController`

```php
$favoriteIds = $request->user()->favorites()->pluck('products.id')->all();

$products = Product::query()
    ->search($request->query('search'))
    ->when($request->query('category'), fn ($q, $c) => $q->where('category', $c))
    ->orderBy('name')
    ->get()
    ->each(fn (Product $p) => $p->is_favorite = in_array($p->id, $favoriteIds, true));
```

نجلب قائمة المفضلة مرة واحدة (بدل استعلام لكل منتج) ثم نضع العلامة في الذاكرة.

### `FavoriteController`

```php
$request->user()->favorites()->syncWithoutDetaching([$product->id]);
```

**Authorization:** لا نقرأ `user_id` من الطلب أبدًا؛ نستخدم
`$request->user()`، فلا يستطيع مستخدم إضافة مفضلة لحساب غيره.

## 5. التحقق (Form Requests)

| الملف | القاعدة البارزة |
|-------|------------------|
| `RegisterRequest` | `unique:users,email`, `Password::min(8)->letters()->numbers()`, `confirmed` |
| `LoginRequest` | `email:rfc`, existence غير مطلوب (لتفادي كشف الحسابات) |
| `ForgotPasswordRequest` | `email:rfc` |
| `VerifyCodeRequest` | `code:digits:6` |
| `ResetPasswordRequest` | `reset_token:min:32` + كلمة مرور جديدة مؤكدة |

`Password::min(8)->letters()->numbers()` قاعدة جاهزة في Laravel تمنع كلمات مثل
`12345678`، ونفس القاعدة مطبقة في Flutter في `Validators.password` لتجربة أفضل
قبل إرسال الطلب.

## 6. الموارد (Resources)

`ProductResource` و`UserResource` يحددان شكل JSON بالضبط:

```php
return [
    'id' => $this->id,
    'name' => $this->name,
    'price' => (float) $this->price,
    'is_favorite' => (bool) ($this->is_favorite ?? false),
];
```

`(float)` مهمة لأن MySQL قد يرجع `DECIMAL` كنص، فتوحيد النوع يمنع أخطاء التحويل
في Dart.

## 7. الإشعارات (Notifications)

`app/Notifications/VerificationCodeNotification.php`

```php
public function via(object $notifiable): array
{
    return ['mail'];
}

public function toMail(object $notifiable): MailMessage
{
    return (new MailMessage)
        ->subject('ProductHub verification code')
        ->greeting('Hello '.$notifiable->name.',')
        ->line('Use the following code to reset your ProductHub password:')
        ->line('**'.$this->code.'**')
        ->line("This code expires in {$this->expiresInMinutes} minutes.");
}
```

يُرسل عبر: `$user->notify(new VerificationCodeNotification($code, 15));`

القناة `mail` تعني أن الرسالة تخرج عبر إعداد `MAIL_MAILER`:

| القيمة | النتيجة |
|--------|---------|
| `log` (افتراضي) | الرسالة تُكتب في `storage/logs/laravel.log` |
| `smtp` | تُرسل فعليًا إلى صندوق البريد |
| `array` | تُحفظ في الذاكرة (للاختبارات) |

## 8. الهجرات والبذور

| الملف | الجدول |
|-------|--------|
| `..._create_users_table.php` | `users`, `password_reset_tokens` |
| `..._create_cache_table.php` | `cache`, `cache_locks` |
| `..._create_jobs_table.php` | `jobs`, `job_batches`, `failed_jobs` |
| `..._create_personal_access_tokens_table.php` | توكنات Sanctum |
| `..._create_products_table.php` | `products` |
| `..._create_favorites_table.php` | `favorites` + قيد فريد |
| `..._create_password_reset_codes_table.php` | أكواد OTP |

`ProductSeeder` يستخدم `updateOrCreate` فلا تتكرر المنتجات، و`DatabaseSeeder`
ينشئ حساب الطالب التجريبي `student@producthub.test / Password123`.

## 9. الاختبارات

```bash
php artisan test
```

| الملف | يغطي |
|-------|------|
| `AuthApiTest` | تسجيل، بريد مكرر، تحقق الحقول، دخول، كلمة مرور خاطئة، حماية المسارات، البروفايل، الخروج |
| `PasswordResetTest` | إرسال OTP، عدم كشف البريد، التدفق الكامل حتى الدخول بكلمة المرور الجديدة، الكود الخاطئ، غياب التوكن، الانتهاء |
| `ProductAndFavoriteApiTest` | جلب المنتجات، البحث والتصفية، التفاصيل، 404، إضافة/حذف/عرض المفضلة، منع التكرار، عزل المستخدمين |

`phpunit.xml` يستخدم SQLite بالذاكرة، فلا حاجة لـ MySQL لتشغيل الاختبارات،
و`MAIL_MAILER=array` يمنع إرسال بريد حقيقي.

## 10. الأمان المطبق

| الخطر | الحل في المشروع |
|-------|-----------------|
| كلمة مرور مكشوفة | `hashed` cast + `$hidden` |
| كود OTP مكشوف | `Hash::make` + `$hidden` |
| تخمين الكود | 5 محاولات + صلاحية 15 دقيقة + Rate Limit |
| تخطي خطوة OTP | `reset_token` إجباري في `reset-password` |
| كشف الحسابات | رسالة موحدة في `forgot-password` والدخول |
| سرقة الرابط | `hash_equals` لمقارنة التوكن |
| وصول غير مصرح | `auth:sanctum` + `$request->user()` |
| هجمات القوة الغاشمة | `throttle` على المسارات العامة |
| SQL Injection | Eloquent/Query Builder مع Binding |
| بقاء جلسة قديمة | حذف كل التوكنات عند تغيير كلمة المرور |

## 11. أوامر مفيدة

```bash
php artisan route:list --path=api     # كل المسارات
php artisan migrate:status            # حالة الهجرات
php artisan migrate:fresh --seed      # إعادة بناء كاملة
php artisan tinker                    # تجربة Eloquent
tail -f storage/logs/laravel.log      # متابعة البريد والأخطاء
```
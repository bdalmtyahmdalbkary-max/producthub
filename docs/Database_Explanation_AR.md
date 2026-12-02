# شرح قاعدة البيانات

## 1. إنشاء قاعدة البيانات

```sql
CREATE DATABASE producthub_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
```

`utf8mb4` ضروري لدعم كل المحارف، و`utf8mb4_unicode_ci` للمقارنة غير الحساسة لحالة الأحرف.

ملف `laravel_backend/database/producthub_db.sql` يحتوي المخطط نفسه مكتوبًا بصيغة SQL
صريحة (جداول، مفاتيح خارجية، فهارس) لمن يريد تنفيذه من phpMyAdmin أو MySQL Workbench،
أو لإرفاقه في التقرير. المسار الطبيعي للمشروع يبقى `php artisan migrate --seed`،
والترحيلات هي المصدر الأدق لأنها قابلة لإعادة التنفيذ والتراجع.

## 2. الجداول

### 2.1 `users`

| العمود | النوع | ملاحظات |
|--------|------|---------|
| `id` | BIGINT UNSIGNED PK | AUTO_INCREMENT |
| `name` | VARCHAR(255) | الاسم الكامل |
| `email` | VARCHAR(255) UNIQUE | يُخزَّن بحروف صغيرة |
| `email_verified_at` | TIMESTAMP NULL | غير مستخدم في هذا المشروع |
| `password` | VARCHAR(255) | **BCrypt hash** لا يُخزَّن النص الأصلي |
| `remember_token` | VARCHAR(100) NULL | من Laravel |
| `created_at`, `updated_at` | TIMESTAMP | |

الفهرس: `UNIQUE(email)` — يمنع تكرار الحساب ويسرّع البحث عند الدخول.

### 2.2 `products`

| العمود | النوع | ملاحظات |
|--------|------|---------|
| `id` | BIGINT PK | |
| `name` | VARCHAR(255) | مفهرس للبحث |
| `category` | VARCHAR(255) | مفهرس للتصفية |
| `price` | DECIMAL(10,2) | وليس FLOAT، لتجنّب أخطاء تقريب العملة |
| `description` | TEXT | |
| `image_url` | VARCHAR(255) | رابط صورة المنتج |
| `stock` | INT UNSIGNED | الكمية المتاحة |
| `created_at`, `updated_at` | TIMESTAMP | |

### 2.3 `favorites`

| العمود | النوع | ملاحظات |
|--------|------|---------|
| `id` | BIGINT PK | |
| `user_id` | BIGINT FK → users.id | `ON DELETE CASCADE` |
| `product_id` | BIGINT FK → products.id | `ON DELETE CASCADE` |
| `created_at`, `updated_at` | TIMESTAMP | |

القيود:

- `UNIQUE(user_id, product_id)` — لا يمكن تكرار نفس المنتج في مفضلة نفس المستخدم.
- `FOREIGN KEY` مع `CASCADE` — حذف المستخدم أو المنتج يحذف صفوف المفضلة تلقائيًا.

### 2.4 `password_reset_codes`

| العمود | النوع | ملاحظات |
|--------|------|---------|
| `id` | BIGINT PK | |
| `user_id` | BIGINT FK → users.id | `CASCADE` |
| `email` | VARCHAR(255) | مفهرس |
| `code_hash` | VARCHAR(255) | **BCrypt hash للكود السداسي**، لا يُخزَّن الكود نفسه |
| `attempts` | TINYINT UNSIGNED | عدد المحاولات الخاطئة (الحد 5) |
| `verified_at` | TIMESTAMP NULL | يمتلئ عند نجاح التحقق |
| `reset_token_hash` | VARCHAR(255) NULL | SHA-256 لتوكن الاستخدام الواحد |
| `expires_at` | TIMESTAMP | صلاحية 15 دقيقة |
| `created_at`, `updated_at` | TIMESTAMP | تستخدم لحساب مهلة إعادة الإرسال |

لماذا لا نستخدم جدول `password_resets` الافتراضي؟ لأن متطلبات الدكتور تنص على
رمز OTP من ستة أرقام مع شاشة Verify Code، وهذا يحتاج حقولًا إضافية
(المحاولات، وقت الانتهاء، توكن الإعادة) فأنشأنا جدولًا مخصصًا واضحًا.

### 2.5 جداول Laravel المساندة

| الجدول | الغرض |
|--------|-------|
| `personal_access_tokens` | توكنات Sanctum (`token` مخزّن كـ SHA-256) |
| `password_reset_tokens` | يبقى متوافقًا مع مُشغّل كلمات المرور الافتراضي |
| `cache`, `cache_locks` | نظام الكاش |
| `jobs`, `job_batches`, `failed_jobs` | نظام الطوابير (غير مستخدم) |
| `migrations` | سجل الهجرات المنفذة |

## 3. العلاقات

```
users 1 ──── N password_reset_codes     (user_id)
users 1 ──── N favorites  N ──── 1 products
users 1 ──── N personal_access_tokens   (tokenable)
```

- **User → Products** عبر `favorites`: علاقة `belongsToMany`
  (`$user->favorites()` في `app/Models/User.php`).
- **Product → Users** عبر `favorites`: علاقة `belongsToMany`
  (`$product->favoritedBy()`).
- **User → PasswordResetCode**: علاقة `hasMany`.

## 4. أوامر الهجرة والبذور

```bash
php artisan migrate          # ينشئ كل الجداول
php artisan migrate:fresh    # يحذف كل الجداول ثم يعيد إنشاءها
php artisan migrate:fresh --seed   # + بيانات المنتجات والحساب التجريبي
php artisan db:seed          # البذور فقط
```

ترتيب الهجرات مهم:

```
0001_01_01_000000_create_users_table
0001_01_01_000001_create_cache_table
0001_01_01_000002_create_jobs_table
2025_01_01_000000_create_personal_access_tokens_table
2025_01_01_000100_create_products_table
2025_01_01_000200_create_favorites_table
2025_01_01_000300_create_password_reset_codes_table
```

`products` قبل `favorites` و`password_reset_codes`، لأن الجدولين يعتمدان على
المفاتيح الخارجية.

## 5. بيانات المنتجات

المنتجات تُزرع من `database/seeders/ProductSeeder.php` عبر
`Product::updateOrCreate(['name' => ...])`، لذلك تشغيل البذور أكثر من مرة لا
ينشئ نسخًا مكررة. عدد المنتجات عشرة موزعة على تصنيفات Audio / Wearables /
Home / Accessories / Sport / Bags.

## 6. استعلامات مهمة يطرحها الدكتور

**جلب المنتجات مع حالة المفضلة:**

```php
$favoriteIds = $request->user()->favorites()->pluck('products.id')->all();
$products = Product::query()->orderBy('name')->get();
$products->each(fn (Product $p) => $p->is_favorite = in_array($p->id, $favoriteIds, true));
```

**لماذا `pluck('products.id')` وليس `pluck('id')`؟** لأن الربط يضم جدولين، وكلاهما
يحتوي عمود `id`، فنحدد الجدول صراحةً لتفادي الغموض.

**إضافة مفضلة دون تكرار:**

```php
$request->user()->favorites()->syncWithoutDetaching([$product->id]);
```

**عزل المفضلة بين المستخدمين:** كل استعلام يبدأ من `$request->user()`، فلا يمكن
لمستخدم قراءة مفضلة غيره حتى لو غيّر الأرقام في الطلب.

## 7. الفهارس (Indexes)

| الجدول | الفهرس | السبب |
|--------|--------|-------|
| `users` | `email` UNIQUE | سرعة الدخول + منع التكرار |
| `products` | `name`, `category` | البحث والتصفية |
| `favorites` | `(user_id, product_id)` UNIQUE | منع التكرار + سرعة الجلب |
| `favorites` | `user_id`, `product_id` (FK) | الربط |
| `password_reset_codes` | `email` | آخر كود لنفس البريد |
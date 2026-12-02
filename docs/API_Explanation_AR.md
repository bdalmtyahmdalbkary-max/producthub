# شرح واجهات API وطريقة الاتصال

## 1. القاعدة

```
http://<host>:8000/api
```

الأمثلة أدناه تفترض `http://127.0.0.1:8000`.

كل الطلبات:

- `Content-Type: application/json`
- `Accept: application/json`
- للطلبات المحمية: `Authorization: Bearer <token>`

## 2. شكل الاستجابات

**نجاح:**

```json
{ "message": "...", "data": { } }
```

**خطأ تحقق (422):**

```json
{
  "message": "The email field is required. (and 2 more errors)",
  "errors": {
    "email": ["The email field is required."],
    "password": ["The password field is required."]
  }
}
```

**غير مصادق (401):**

```json
{ "message": "Unauthenticated." }
```

## 3. المسارات العامة

### POST `/api/register`

```json
{
  "name": "Sara Ali",
  "email": "sara@example.com",
  "password": "Password123",
  "password_confirmation": "Password123"
}
```

`201 Created`

```json
{
  "message": "Account created successfully.",
  "token": "1|q9Xh...",
  "token_type": "Bearer",
  "user": { "id": 1, "name": "Sara Ali", "email": "sara@example.com", "member_since": "2026-12-02" }
}
```

قواعد التحقق (`app/Http/Requests/Api/RegisterRequest.php`): الاسم 3–100 حرف،
البريد صالح وغير مستخدم، كلمة المرور 8 أحرف على الأقل وتحتوي حروفًا وأرقامًا
ومطابقة لتأكيدها.

### POST `/api/login`

```json
{ "email": "sara@example.com", "password": "Password123" }
```

`200 OK` بنفس شكل التسجيل. بيانات خاطئة → `422` مع رسالة على حقل `email`،
بنفس النص لحالتَي «البريد غير موجود» و«كلمة المرور خاطئة» لمنع كشف الحسابات.

### POST `/api/forgot-password`

```json
{ "email": "sara@example.com" }
```

`201 Created`

```json
{
  "message": "If this email is registered, a verification code has been sent.",
  "expires_in_minutes": 15,
  "resend_after_seconds": 60
}
```

- البريد غير المسجل → `200` بنفس الرسالة (لا نكشف وجود الحساب).
- طلب متكرر قبل 60 ثانية → `429` مع `retry_after`.

### POST `/api/verify-code`

```json
{ "email": "sara@example.com", "code": "482913" }
```

`200 OK`

```json
{
  "message": "Code verified. You can now set a new password.",
  "reset_token": "b7K2...48 حرفًا"
}
```

أخطاء محتملة (`422` على الحقل `code`): لا يوجد طلب، انتهت الصلاحية، تجاوز
المحاولات، الكود غير صحيح.

### POST `/api/reset-password`

```json
{
  "email": "sara@example.com",
  "reset_token": "b7K2...",
  "password": "NewPassword456",
  "password_confirmation": "NewPassword456"
}
```

`200 OK`

```json
{ "message": "Password updated successfully. You can log in now." }
```

بعد النجاح: تُحدَّث كلمة المرور، **تُحذف كل توكنات المستخدم**، ويُحذف سجل الكود.

## 4. المسارات المحمية (Bearer Token)

### GET `/api/user`

```json
{
  "user": {
    "id": 1,
    "name": "Sara Ali",
    "email": "sara@example.com",
    "member_since": "2026-12-02",
    "favorites_count": 2
  }
}
```

### POST `/api/logout`

يحذف التوكن المستخدم في هذا الطلب فقط.

```json
{ "message": "Logged out successfully." }
```

### GET `/api/products`

معاملات اختيارية: `?search=lamp&category=Home`

```json
{
  "data": [
    {
      "id": 3,
      "name": "Lumen Desk Lamp",
      "category": "Home",
      "price": 79,
      "description": "Minimal LED desk lamp...",
      "image_url": "https://images.unsplash.com/...",
      "stock": 40,
      "is_favorite": false
    }
  ],
  "meta": { "total": 1, "categories": ["Audio", "Bags", "Home"] }
}
```

### GET `/api/products/{id}`

```json
{ "data": { "id": 3, "name": "Lumen Desk Lamp", "...": "..." } }
```

معرّف غير موجود → `404`.

### GET `/api/favorites`

```json
{ "data": [ { "id": 3, "...": "...", "is_favorite": true } ], "meta": { "total": 1 } }
```

### POST `/api/favorites/{id}`

`201 Created`

```json
{ "message": "Product added to favorites.", "product_id": 3 }
```

تكرار الطلب لا ينشئ صفًا جديدًا (بفضل `syncWithoutDetaching` والقيود الفريدة).

### DELETE `/api/favorites/{id}`

```json
{ "message": "Product removed from favorites." }
```

## 5. كيف يتصل Flutter بـ Laravel؟

```dart
// lib/services/api_client.dart
Uri _uri(String path, [Map<String, String>? query]) {
  final base = Uri.parse(AppConfig.apiBaseUrl);      // http://10.0.2.2:8000/api
  final normalized = path.startsWith('/') ? path.substring(1) : path;
  return base.replace(path: '${base.path}/$normalized'.replaceAll('//', '/'), queryParameters: query);
}

Map<String, String> get _headers => {
  'Accept': 'application/json',
  'Content-Type': 'application/json',
  if (token != null) 'Authorization': 'Bearer $token',
};
```

ثم:

```dart
final response = await _client.get(_uri('/products'), headers: _headers)
    .timeout(AppConfig.requestTimeout);

final decoded = jsonDecode(response.body) as Map<String, dynamic>;
```

| الطبقة | الملف | الدور |
|--------|-------|-------|
| عنوان الخادم | `config/app_config.dart` | `API_BASE_URL` |
| HTTP + ترويسات + JSON | `services/api_client.dart` | كل الطلبات تمر من هنا |
|端点 محددة | `services/auth_service.dart`, `product_service.dart`, `password_reset_service.dart` | دوال واضحة لكل عملية |
| تحويل الأخطاء | `services/api_exception.dart` | رسائل مفهومة للمستخدم |
| الحالة | `providers/auth_provider.dart` | يحفظ التوكن ويحدّث الواجهة |

## 6. معالجة الأخطاء

| الحالة | ما يحدث في التطبيق |
|--------|--------------------|
| لا إنترنت (`SocketException`) | «No internet connection…» |
| انتهاء المهلة (`TimeoutException`) | «The server took too long…» |
| تعذّر الوصول للخادم (`ClientException`) | رسالة تطلب تشغيل Laravel |
| `401` | `onUnauthorized` يمسح الجلسة ويعيد المستخدم إلى Login |
| `422` | عرض أول رسالة تحقق أسفل الحقل المعني أو في SnackBar |
| `429` | عرض مهلة الانتظار قبل إعادة إرسال الكود |
| `500/503` | «The server is unavailable right now» |
| JSON غير صالح | «Unexpected server response» |

## 7. اختبار سريع بـ curl

```bash
BASE=http://127.0.0.1:8000/api

# 1) تسجيل
curl -s -X POST $BASE/register -H 'Accept: application/json' \
  -H 'Content-Type: application/json' \
  -d '{"name":"Sara Ali","email":"sara@example.com","password":"Password123","password_confirmation":"Password123"}'

# 2) دخول وحفظ التوكن
TOKEN=$(curl -s -X POST $BASE/login -H 'Accept: application/json' \
  -H 'Content-Type: application/json' \
  -d '{"email":"sara@example.com","password":"Password123"}' | python3 -c 'import sys,json;print(json.load(sys.stdin)["token"])')

# 3) منتجات
curl -s $BASE/products -H "Authorization: Bearer $TOKEN" -H 'Accept: application/json'

# 4) مفضلة
curl -s -X POST $BASE/favorites/1 -H "Authorization: Bearer $TOKEN" -H 'Accept: application/json'

# 5) خروج
curl -s -X POST $BASE/logout -H "Authorization: Bearer $TOKEN" -H 'Accept: application/json'
```
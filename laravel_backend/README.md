# ProductHub REST API — Laravel 11

Backend for the ProductHub Flutter client: Sanctum token authentication,
MySQL storage, OTP password reset through Laravel Notifications.

## Requirements

- PHP 8.2+ with `pdo_mysql`, `mbstring`, `openssl`, `tokenizer`, `xml`, `ctype`, `json`
- Composer 2
- MySQL 8 (or MariaDB 10.6)

## Install

```bash
composer install
cp .env.example .env
php artisan key:generate
```

> Do **not** run `php artisan install:api`: the Sanctum migration and
> `routes/api.php` are already included. Running it would try to create
> `personal_access_tokens` twice.

Create the database, then set the credentials in `.env`:

```sql
CREATE DATABASE producthub_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
```

```dotenv
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=producthub_db
DB_USERNAME=root
DB_PASSWORD=your_password
```

Migrate and seed the catalog:

```bash
php artisan migrate
php artisan db:seed
```

Serve it so a phone/emulator can reach it:

```bash
php artisan serve --host=0.0.0.0 --port=8000
```

## Endpoints

| Method | Path | Auth |
|--------|------|------|
| POST | `/api/register` | public |
| POST | `/api/login` | public |
| POST | `/api/forgot-password` | public |
| POST | `/api/verify-code` | public |
| POST | `/api/reset-password` | public |
| GET | `/api/user` | Bearer |
| POST | `/api/logout` | Bearer |
| GET | `/api/products` | Bearer |
| GET | `/api/products/{id}` | Bearer |
| GET | `/api/favorites` | Bearer |
| POST | `/api/favorites/{id}` | Bearer |
| DELETE | `/api/favorites/{id}` | Bearer |

Full request/response examples: `../docs/API_Explanation_AR.md`.

## OTP email

Default `MAIL_MAILER=log` writes the email to `storage/logs/laravel.log`:

```bash
tail -f storage/logs/laravel.log
```

For a real inbox set SMTP in `.env` (Mailtrap is the easiest for a demo):

```dotenv
MAIL_MAILER=smtp
MAIL_HOST=sandbox.smtp.mailtrap.io
MAIL_PORT=2525
MAIL_USERNAME=...
MAIL_PASSWORD=...
MAIL_FROM_ADDRESS="no-reply@producthub.test"
```

`OTP_EXPOSE_IN_RESPONSE=true` (local only) also returns `debug_code` in the
`forgot-password` response, useful when no mailbox is available.

## Tests

```bash
php artisan test
```

Feature tests use an in-memory SQLite database (`phpunit.xml`), so they run
without MySQL and cover auth, the whole OTP reset flow, products and favorites.

## Security notes

- Passwords and OTPs are hashed (`Hash::make`); the plain OTP only exists in the email.
- OTP: 15 minute expiry, max 5 attempts, 60 second resend cooldown.
- `verify-code` returns a one-time `reset_token` (SHA-256 compared with `hash_equals`)
  required by `reset-password`, so the OTP step cannot be skipped.
- `forgot-password` answers identically for unknown emails (no account enumeration).
- Changing the password revokes every Sanctum token of that user.
- Favorites are always written for `$request->user()`, never for a client-sent id.
- Public auth routes are rate limited (`throttle`).
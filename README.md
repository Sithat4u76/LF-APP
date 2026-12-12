# NUBB Lost & Found

Flutter Android/web frontend, Laravel REST API, and a separate Laravel web reviewer dashboard. The project is a functional development prototype; see **Safety and remaining work** before using real data.

## Upgrade an existing installation without losing data

1. Stop the old Laravel server. Back up the *entire* old backend folder, especially `.env`, `database/database.sqlite`, and `storage/app/private` (uploaded evidence and images). If you use MySQL instead of SQLite, back up that database separately.
2. Extract this update into a **new folder**. Copy the old backend `.env` into the new `backend` folder. For SQLite, also copy the old `database/database.sqlite`. Copy the contents of the old `storage/app/private` folder into the new `backend/storage/app/private` folder. Do not replace the old project until you have confirmed the backup.
3. Configure SMTP and `APP_URL` in the copied `.env` as described below. Keep the old `APP_KEY`; do not run `key:generate` on an existing installation.
4. In PowerShell, from the **new** `backend` folder:

```powershell
composer install
php artisan optimize:clear
php artisan migrate
php artisan test
php artisan serve
```

Do **not** run `migrate:fresh`: it deletes database tables and data. The new migration adds the profile-photo column. Existing users who did not verify an email must now sign in and use the verification screen; some older accounts may need to fill in their student ID again because the earlier version failed to save it.
5. In a second PowerShell window, open the **new project root** (the folder containing `pubspec.yaml`):

```powershell
flutter pub get
flutter test
flutter run -d chrome
```

Keep Laravel running. On Chrome the default API is `http://127.0.0.1:8000/api/v1`. Create an account, follow the email verification link, return to the app and tap **I have verified my email**. Reports appear in My Reports immediately, but public listings only show approved reports.

## Fresh backend installation

Requirements: PHP 8.3+ with Laravel extensions including PDO SQLite, Composer, Flutter, and SMTP account. From `backend`:

```powershell
composer install
Copy-Item .env.example .env
php artisan key:generate
if (!(Test-Path database/database.sqlite)) { New-Item database/database.sqlite -ItemType File }
# Edit .env for SMTP and APP_URL before registering accounts.
php artisan migrate
php artisan test
php artisan serve
```

## Configure SMTP privately

In `backend/.env`, set `MAIL_MAILER=smtp`, `MAIL_HOST`, `MAIL_PORT`, `MAIL_USERNAME`, `MAIL_PASSWORD`, `MAIL_FROM_ADDRESS`, and `MAIL_FROM_NAME` using your mail provider's instructions. Set `MAIL_SCHEME` according to the provider; commonly SMTP with STARTTLS uses port 587, while implicit TLS uses port 465. Use proper quoting for values with special characters. Do **not** share `.env`, SMTP passwords or application keys. Run `php artisan optimize:clear` after editing and restart the server.

Set `APP_URL` to the backend address where the recipient can open email links. For an email opened in a browser on the same PC during local testing, `APP_URL=http://localhost:8000` is suitable. For other devices or production, use a reachable backend domain and HTTPS. Verification links are signed and expire; password reset links are one-time and expire. A local address is not reachable from another device merely because the phone received the email. Real delivery depends on your provider, sender verification and configuration. If sending fails, check the Laravel log and provider settings; reset requests intentionally return a generic response to avoid revealing account existence.

## Reviewer dashboard

The web dashboard is served by Laravel at `http://localhost:8000/admin` for local use. It supports pending report approval/rejection, pending claim review, private evidence download, marked-return actions, and a view of flagged posts. Only verified accounts with the database role `admin` may use it. No default administrator or publicly accessible role-grant endpoint exists.

To provision the first admin locally: register a normal account and verify its email, then from a trusted terminal in `backend` run `php artisan tinker`. In the Tinker prompt, replace the sample address with that exact account's address:

```php
$u = \App\Models\User::where('email', 'your-verified-email@example.com')->firstOrFail();
$u->role = 'admin';
$u->save();
exit
```

Then visit `/admin` and sign in with that account. Grant roles only to authorized reviewers; never put real credentials in source code. Reviewers can approve/reject reports, review claims, mark claimed items as returned, and resolve or dismiss flagged posts.

## Android and network configuration

For the Android emulator, the Flutter API defaults to `http://10.0.2.2:8000/api/v1`. Start Laravel, then run:

```powershell
flutter run -d <device-id>
```

The device ID is shown by `flutter devices`. A physical phone needs a network-reachable backend URL supplied at build time, for example:

```powershell
flutter run -d <device-id> --dart-define=API_BASE_URL=http://YOUR-PC-IP:8000/api/v1
```

For development only, you may start Laravel on `0.0.0.0` and allow the port through the firewall on a trusted network. This can expose the development server to others. Use only test data and stop it afterward. Android debug builds permit HTTP; release builds require HTTPS. Never send real passwords or evidence over HTTP. For production use a trusted HTTPS domain, restrict CORS and configure secure hosting and network access.

## Safety and remaining work

- Tests cover account verification/reset, admin access, private evidence, report and claim API workflows; a local SMTP sink accepted test mail. Actual provider delivery, real Chrome interaction, and Android device/image-picker testing were not completed in this workspace.
- This is not independently security-audited or production-ready. Before real deployment, add and verify SMTP deliverability, HTTPS, deployment settings, rate limits, token expiration/rotation, session revocation policy, an audit trail, a flag-resolution workflow, retention/deletion policy, backups, monitoring, and privacy/legal review. Test concurrency against the production database; SQLite is for local development.
- Lists currently load all pages before filtering locally. User-entered content and backend notifications are not automatically translated. Browser secure storage does not provide the same protections as an Android keystore.
- PHP/Composer dependencies, Flutter generated files, `.env`, the database and private uploads are intentionally not included in the ZIP. They are installed or copied during setup.

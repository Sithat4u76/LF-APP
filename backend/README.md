# NUBB Laravel API and admin dashboard

See the project-root README for setup, SMTP configuration, safe upgrade instructions, administrator provisioning and security limitations. This folder contains the Laravel 13 API and the separate web dashboard at `/admin`.

API routes can be inspected with `php artisan route:list --path=api/v1`. Use Sanctum bearer tokens with `Accept: application/json`. Unverified users may authenticate, view `/me`, resend verification and log out, but cannot submit reports or access private user operations until verified. Registration sends a signed verification email. `POST /api/v1/forgot-password` accepts `email` and always returns a generic response; its email points to the backend reset form. The profile photo is accessible only to the authenticated owner at `GET /api/v1/me/photo`; upload it as multipart `photo` to `POST /api/v1/me/photo`.

No `.env`, database, private evidence or `vendor` dependencies are supplied. When upgrading, back up and preserve the existing `APP_KEY`, database and private uploads. Run `composer install`, `php artisan optimize:clear`, and `php artisan migrate` (never `migrate:fresh` on data you want to keep).

## Android push notifications

The Flutter Android app registers its FCM token with the authenticated API. To enable server-to-device delivery, open Firebase Console and go to **Project settings → Service accounts → Generate new private key**. Save the downloaded JSON as `backend/storage/app/private/firebase-service-account.json`. Do not commit or share the file; the backend `.gitignore` excludes it.

Enable the Firebase Cloud Messaging API for the Firebase project if Google Cloud requests it. Then run `composer install`, `php artisan migrate`, and restart the API. Report and claim moderation notifications will be sent to registered Android devices. Delivery failures are logged in `storage/logs/laravel.log`; push delivery does not undo a successful moderation action.

## Demo data

`php artisan db:seed --force` creates one verified admin, two demo users, sample items, a pending claim, and a pending flag. It is repeatable and does not delete unrelated records or change existing account credentials/roles. Configure unused `SEED_ADMIN_EMAIL`, `SEED_ADMIN_PASSWORD`, and `SEED_DEMO_PASSWORD` values in the server environment first; both passwords must be at least 16 characters. The admin uses the configured admin email/password, and both demo users use `SEED_DEMO_PASSWORD`. Demo emails can be changed with `SEED_REPORTER_EMAIL` and `SEED_CLAIMANT_EMAIL`. If a configured email already exists with a different role, seeding stops rather than changing that account.

For a disposable local database only, `php artisan migrate:fresh --seed` drops and recreates every database table before seeding. Never run this reset command against an online database or any database whose data must be retained. Do not commit seed passwords to source control.

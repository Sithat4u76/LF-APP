# NUBB Laravel API and admin dashboard

See the project-root README for setup, SMTP configuration, safe upgrade instructions, administrator provisioning and security limitations. This folder contains the Laravel 13 API and the separate web dashboard at `/admin`.

API routes can be inspected with `php artisan route:list --path=api/v1`. Use Sanctum bearer tokens with `Accept: application/json`. Unverified users may authenticate, view `/me`, resend verification and log out, but cannot submit reports or access private user operations until verified. Registration sends a signed verification email. `POST /api/v1/forgot-password` accepts `email` and always returns a generic response; its email points to the backend reset form. The profile photo is accessible only to the authenticated owner at `GET /api/v1/me/photo`; upload it as multipart `photo` to `POST /api/v1/me/photo`.

No `.env`, database, private evidence or `vendor` dependencies are supplied. When upgrading, back up and preserve the existing `APP_KEY`, database and private uploads. Run `composer install`, `php artisan optimize:clear`, and `php artisan migrate` (never `migrate:fresh` on data you want to keep).

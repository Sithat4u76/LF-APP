# LF-APP
Smart Lost & Found Campus
Flutter mobile application, Laravel REST API, and web-based reviewer dashboard
Smart Lost & Found Campus is a campus-focused application designed to help students and staff report lost belongings, share details about found items, and request the return of their property. This version is branded for the National University of Battambang (NUBB).

Important: This project is a development prototype, not a production-ready or independently security-audited product. Buyers should review the known limitations and complete their own testing, security work, hosting configuration, and release preparation before using real personal data or offering the application to users.

Who is it for?
The project can serve as a starting point for universities or other organizations that want to develop a centralized lost-and-found service. It currently uses campus-specific categories, locations, and NUBB branding; adapting it to another organization requires changes and permission to use any protected names or branding.

Included functionality
Mobile and web client
Registration and login using the Laravel API
Email verification and password-reset request flow
Lost and found item reports with descriptions, locations, dates, and optional photos
Approved item listings with search, category, location, date, and sorting controls
Ownership claims with explanations and optional private evidence
Personal report and claim status tracking
In-app notification list and read/unread status
Profile editing and profile-photo upload
English and Khmer interface resources
Responsive Flutter interface with Android and web project folders
Password-reset links open a Laravel web form. User-entered content and backend notification messages are not automatically translated.

Reviewer dashboard
A separate Laravel web dashboard is available for verified administrator accounts. It supports:

Reviewing and approving or rejecting pending item reports
Reviewing and approving or rejecting ownership claims
Accessing private claim evidence when authorized
Marking claimed items as returned
Viewing flagged posts
Flagged posts are currently view-only; the dashboard does not include a flag-resolution workflow.

How it works
A user registers, receives an email verification link, and verifies their account.
The user submits a lost or found item report.
A reviewer approves or rejects the report. Only approved items appear in the public listing.
A different verified user may submit a claim for an approved, available found item.
A reviewer checks the claim and can approve or reject it. An approved claim marks the item as claimed; the reviewer may later mark it returned.
Technology stack
Component	Technology
Client	Flutter, Dart, Material Design 3
State management	Provider
Navigation	GoRouter
HTTP client	Dio
Backend	Laravel 13 and PHP 8.3+
API authentication	Laravel Sanctum bearer tokens
Local development database	SQLite through Laravel migrations
Preferences and remembered token	SharedPreferences and Flutter Secure Storage
Images	Image Picker and private backend file storage
Languages	English and Khmer ARB resources; Noto Sans Khmer
Admin interface	Laravel server-rendered web dashboard
Firebase is not included or connected. MySQL and other production databases require separate configuration and testing; SQLite is the current development default.

Source structure
text

project-root/
├── lib/                     # Flutter application source
│   ├── app/                 # Application, routing, and providers
│   ├── core/                # Shared widgets and localization
│   ├── data/                # Models and API services
│   ├── features/            # Screens and feature UI
│   └── l10n/                # English and Khmer resources
├── android/                 # Android platform files
├── web/                     # Flutter web platform files
├── assets/                  # Font and other assets
├── test/                    # Flutter tests
├── backend/                 # Laravel API and admin dashboard
│   ├── app/
│   ├── database/migrations/
│   ├── resources/views/
│   ├── routes/
│   └── tests/
└── pubspec.yaml
The repository contains source code; installed dependencies, an actual .env file, database data, and private uploads must be supplied separately. Do not assume an APK, signed release build, hosting service, domain, SMTP account, or support service is included unless the seller explicitly agrees to provide it.

System requirements
For local development and testing:

Flutter SDK compatible with the project: Flutter 3.35 or later, Dart 3.9 or later
Android Studio, Android SDK, and an emulator or physical Android device for Android development
A compatible JDK; the Android project targets Java 17
PHP 8.3 or later and Composer
PHP extensions required by Laravel, including PDO SQLite, SQLite, mbstring, OpenSSL, fileinfo, curl, XML, and ZIP
PHP GD extension to run the image-related backend tests
An SMTP service for real verification and password-reset emails
Chrome if testing the web client locally
Version requirements should be checked against the buyer's operating system and currently installed tooling. Additional server packages, disk space, TLS certificates, and operational services depend on the chosen hosting environment.

Local setup: Laravel backend
The following example is for a fresh installation on Windows using PowerShell. See the included project documentation before upgrading an existing installation.

Open a terminal in the backend folder.
Install dependencies and initialize the environment:
PowerShell

composer install
Copy-Item .env.example .env
php artisan key:generate
if (!(Test-Path database/database.sqlite)) { New-Item database/database.sqlite -ItemType File }
Edit .env to configure the local database, a suitable APP_URL, and SMTP settings. Then run:
PowerShell

php artisan migrate
php artisan test
php artisan serve
The local development API is normally available at:

text

http://127.0.0.1:8000/api/v1
php artisan serve is a development server, not a production deployment method.

Email configuration
Configure MAIL_MAILER, MAIL_HOST, MAIL_PORT, MAIL_USERNAME, MAIL_PASSWORD, MAIL_FROM_ADDRESS, and MAIL_FROM_NAME using the buyer's SMTP provider. Configure MAIL_SCHEME as required by that provider. Set APP_URL to the backend URL that recipients can actually open from their email client.

After changing .env, clear cached configuration and restart the server:

PowerShell

php artisan optimize:clear
Email verification and password reset cannot be relied on until SMTP credentials, sender identity, link URL, and actual delivery are configured and tested. Reset requests intentionally return a generic response whether or not the account exists.

Existing-installation warning
Before updating a running project, back up the existing .env, APP_KEY, database, and storage/app/private uploads. Preserve the existing key and data; do not run key:generate again or use migrate:fresh on a database you want to keep. Review and apply migrations with php artisan migrate after a backup.

Local setup: Flutter client
Keep the backend running. From another terminal in the project root:

PowerShell

flutter pub get
flutter test
flutter run -d chrome
For an Android emulator or device:

PowerShell

flutter devices
flutter run -d <device-id>
Default API addresses:

Chrome on the backend PC: http://127.0.0.1:8000/api/v1
Android emulator: http://10.0.2.2:8000/api/v1
For another device or a deployed backend, set the API URL at build time:

PowerShell

flutter run -d <device-id> --dart-define=API_BASE_URL=https://your-api-domain.example/api/v1
Use a real, reachable HTTPS domain in a deployed build. The example domain above is a placeholder. Debug Android builds permit local HTTP for development; release use requires HTTPS. Never send real passwords or ownership evidence over unsecured HTTP.

First administrator
There is no default admin account. For local setup, register a normal account, verify its email, and then use a trusted backend terminal:

PowerShell

php artisan tinker
Inside Tinker, replace the example email with the verified user's actual email:

PHP

$u = \App\Models\User::where('email', 'verified-admin@example.com')->firstOrFail();
$u->role = 'admin';
$u->save();
exit
The local reviewer portal is normally http://localhost:8000/admin. Grant administrator access only to authorized personnel. No public API endpoint is provided for granting the role.

Deployment and Android release considerations
Hosting has not been specified, so the project does not include a provider-specific deployment recipe. Before a buyer deploys it:

Select a hosting environment compatible with Laravel 13 and PHP 8.3+. Configure a production database, backups, private file storage, SMTP, and monitoring. Test the chosen database and concurrent claim workflows.
Serve the Laravel app through its public/ directory using a properly configured web server. Protect .env, private storage, credentials, logs, and administrative access; do not expose the project root or use the local development server as the production server.
Configure a reachable HTTPS domain, APP_URL, APP_ENV=production, APP_DEBUG=false, appropriate CORS and proxy settings, and secure cookies/sessions. Test verification and reset links from the devices that will open them.
Run migrations against the intended database after taking a backup. Never run destructive reset commands against data that must be retained. Keep uploaded evidence and photos private, and test authorization and backup/restore procedures.
Set the Flutter API_BASE_URL to the HTTPS API address when building. Test registration, reports, claims, images, notifications, language switching, and admin review end to end on the target devices.
Configure a unique Android application ID, branding, app icons, release version, and a private release signing key. The current Android release configuration uses a debug signing configuration; it is not ready for store distribution until proper release signing is configured. Keep the signing key and passwords secret and back them up securely.
Perform an independent security and privacy review before using real data. Address token expiry and revocation, role management, rate limits, audit logging, file retention/deletion, abuse handling, monitoring, and legal obligations.
A custom deployment, store publication, production hosting, domain, email service, and ongoing maintenance are separate tasks unless expressly agreed with the seller.

Testing performed and limitations
During development in the project workspace:

Laravel automated tests passed, including account and reviewer authorization scenarios.
Flutter automated tests and separate local live API tests passed.
A local SMTP test sink accepted verification mail.
A Flutter web debug build completed.
These checks do not establish that the buyer's SMTP provider will deliver email, that deployment is secure, or that every UI flow works on every Android device. A full Chrome interaction test and Android device/image-picker testing were not completed in that workspace.

Known limitations
Report and claim deletion is not implemented; full CRUD is incomplete.
Flagged posts can be viewed but do not have a complete resolution workflow.
Lists are fetched page by page and filtered locally in the client; large datasets may need server-side pagination and filtering.
SMTP delivery, email links, and hosting must be configured and tested by the operator.
Token lifetime and browser session revocation policies, audit logging, data retention, backups, and moderation operations need additional work for production.
SQLite is intended for local development; production database behavior and concurrency need separate verification.
Browser secure storage does not offer the same protections as an Android keystore.
Localization covers interface resources, not automatic translation of all submitted content or server notifications.
The current release signing configuration uses debug signing and must be replaced.

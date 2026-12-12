#!/usr/bin/env bash
set -euo pipefail

PORT="${PORT:-10000}"

# Configure Apache to listen on Render's assigned PORT
sed -i "s/Listen 80/Listen ${PORT}/g" /etc/apache2/ports.conf
sed -i "s/<VirtualHost \*:80>/<VirtualHost *:${PORT}>/g" /etc/apache2/sites-available/000-default.conf

# Ensure runtime directories exist and are writable
mkdir -p storage/framework/cache storage/framework/sessions storage/framework/views storage/logs storage/app/private/items storage/app/private/claim-evidence storage/app/private/profile-photos bootstrap/cache
chown -R www-data:www-data storage bootstrap/cache

# Optional: materialize Firebase service-account JSON from env var (for Render Free Tier)
if [ -n "${FIREBASE_CREDENTIALS_JSON:-}" ]; then
    printf '%s' "${FIREBASE_CREDENTIALS_JSON}" > storage/app/private/firebase-service-account.json
    chown www-data:www-data storage/app/private/firebase-service-account.json
    chmod 600 storage/app/private/firebase-service-account.json
fi

# Cache Laravel config/routes/views and run database migrations safely
php artisan config:cache
php artisan route:cache
php artisan view:cache
php artisan migrate --force

exec apache2-foreground

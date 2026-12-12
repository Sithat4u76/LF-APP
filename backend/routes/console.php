<?php

use App\Models\DeviceToken;
use App\Models\User;
use App\Models\UserNotification;
use App\Services\FirebasePushService;
use App\Services\TelegramAlertService;
use App\Services\TelegramBotService;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Artisan::command('telegram:test', function (TelegramAlertService $telegram) {
    if (! $telegram->isConfigured()) {
        $this->error('Telegram is not configured. Set TELEGRAM_BOT_TOKEN and TELEGRAM_ADMIN_CHAT_ID in backend/.env, then run php artisan optimize:clear.');

        return 1;
    }

    $sent = $telegram->sendMessage(
        "<b>[NUBB Lost &amp; Found] Telegram Test Alert</b>\nAdmin notifications are connected and working."
    );

    if (! $sent) {
        $this->error('Failed to send Telegram test message. Check storage/logs/laravel.log for details.');

        return 1;
    }

    $this->info('Telegram test alert sent successfully!');

    return 0;
})->purpose('Send a test admin alert to the configured Telegram chat');

Artisan::command('telegram:poll', function (TelegramAlertService $telegram, TelegramBotService $bot) {
    if (! $telegram->isConfigured()) {
        $this->error('Telegram is not configured. Set TELEGRAM_BOT_TOKEN and TELEGRAM_ADMIN_CHAT_ID in backend/.env, then run php artisan optimize:clear.');

        return 1;
    }

    $this->info('Listening for Telegram admin commands and button clicks... Press Ctrl+C to stop.');
    $offset = 0;

    while (true) {
        try {
            $updates = $telegram->getUpdates($offset, 25);
            foreach ($updates as $update) {
                $offset = ((int) ($update['update_id'] ?? 0)) + 1;
                $bot->handleUpdate($update);
                $this->line('Processed update #'.($offset - 1));
            }
        } catch (\Throwable $e) {
            $this->warn('Polling error: '.$e->getMessage());
            sleep(3);
        }
    }
})->purpose('Poll Telegram for admin commands and inline approve/reject button clicks (for local development)');

Artisan::command('firebase:test {email} {--message=Test push notification from NUBB Lost & Found}', function (FirebasePushService $push) {
    $email = strtolower(trim((string) $this->argument('email')));
    $user = User::where('email', $email)->first();
    if (! $user) {
        $this->error("User not found: {$email}");

        return 1;
    }

    $credentialsPath = config('services.firebase.credentials');
    if (! is_string($credentialsPath) || ! is_file($credentialsPath)) {
        $this->error("Firebase service-account JSON not found at: {$credentialsPath}");

        return 1;
    }

    $tokenCount = DeviceToken::where('user_id', $user->id)->count();
    if ($tokenCount === 0) {
        $this->error("No registered Android FCM device tokens for {$email}. Sign in on an Android emulator/device first so the app calls POST /api/v1/me/fcm-token.");

        return 1;
    }

    $notification = UserNotification::create([
        'user_id' => $user->id,
        'type' => 'test_push',
        'message' => (string) $this->option('message'),
    ]);

    $push->send($notification);
    $this->info("Dispatched FCM push notification #{$notification->id} to {$tokenCount} device(s) for {$email}. Check the Android device and storage/logs/laravel.log for any delivery errors.");

    return 0;
})->purpose('Send a test Firebase Cloud Messaging push notification to a user');

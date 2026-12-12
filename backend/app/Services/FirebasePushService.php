<?php

namespace App\Services;

use App\Models\DeviceToken;
use App\Models\UserNotification;
use Google\Auth\Credentials\ServiceAccountCredentials;
use GuzzleHttp\Exception\GuzzleException;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\RequestException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use JsonException;
use LogicException;
use RuntimeException;

class FirebasePushService
{
    public function send(UserNotification $notification): void
    {
        $devices = DeviceToken::where('user_id', $notification->user_id)->get();
        if ($devices->isEmpty()) {
            return;
        }

        $credentialsPath = config('services.firebase.credentials');
        if (! is_string($credentialsPath) || ! is_file($credentialsPath)) {
            Log::warning('FCM push skipped because Firebase credentials are not configured.');

            return;
        }

        try {
            $credentialsJson = file_get_contents($credentialsPath);
            if ($credentialsJson === false) {
                throw new RuntimeException('Could not read Firebase service-account JSON.');
            }
            $credentials = json_decode($credentialsJson, true, 512, JSON_THROW_ON_ERROR);
            if (! is_array($credentials)) {
                throw new RuntimeException('Firebase service-account JSON must contain an object.');
            }
            $projectId = $credentials['project_id'] ?? null;
            if (! is_string($projectId) || $projectId === '') {
                throw new RuntimeException('Firebase service-account JSON has no project_id.');
            }

            $accessToken = Cache::remember(
                'firebase.fcm.access_token.'.$projectId,
                now()->addMinutes(55),
                function () use ($credentials): string {
                    $serviceAccount = new ServiceAccountCredentials(
                        ['https://www.googleapis.com/auth/firebase.messaging'],
                        $credentials,
                    );
                    $token = $serviceAccount->fetchAuthToken()['access_token'] ?? null;
                    if (! is_string($token) || $token === '') {
                        throw new RuntimeException('Google OAuth did not return an access token.');
                    }

                    return $token;
                },
            );
        } catch (GuzzleException|JsonException|LogicException|RuntimeException $exception) {
            Log::error('FCM credentials or OAuth token could not be loaded.', [
                'error' => $exception->getMessage(),
            ]);

            return;
        }

        $url = "https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send";
        foreach ($devices as $device) {
            try {
                Http::withToken($accessToken)
                    ->acceptJson()
                    ->timeout(10)
                    ->post($url, [
                        'message' => [
                            'token' => $device->token,
                            'notification' => [
                                'title' => 'NUBB Lost & Found',
                                'body' => $notification->message,
                            ],
                            'data' => [
                                'notification_id' => (string) $notification->id,
                                'type' => $notification->type,
                            ],
                        ],
                    ])
                    ->throw();
            } catch (ConnectionException|RequestException $exception) {
                Log::error('FCM push delivery failed.', [
                    'notification_id' => $notification->id,
                    'device_token_id' => $device->id,
                    'error' => $exception->getMessage(),
                ]);
            }
        }
    }
}

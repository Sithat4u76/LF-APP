<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\TelegramBotService;
use Illuminate\Http\Request;

class TelegramWebhookController extends Controller
{
    public function handle(Request $request, TelegramBotService $bot)
    {
        $expectedSecret = config('services.telegram.webhook_secret');
        if (is_string($expectedSecret) && trim($expectedSecret) !== '') {
            $provided = (string) $request->header('X-Telegram-Bot-Api-Secret-Token', '');
            abort_unless(hash_equals(trim($expectedSecret), $provided), 403);
        }

        $bot->handleUpdate($request->all());

        return response()->json(['ok' => true]);
    }
}

<?php

namespace App\Services;

use App\Models\Claim;
use App\Models\Item;
use App\Models\PostFlag;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\RequestException;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class TelegramAlertService
{
    public function isConfigured(): bool
    {
        $token = config('services.telegram.bot_token');
        $chatId = config('services.telegram.admin_chat_id');

        return is_string($token) && trim($token) !== ''
            && is_string($chatId) && trim($chatId) !== '';
    }

    public function adminChatId(): string
    {
        return trim((string) config('services.telegram.admin_chat_id'));
    }

    private function apiUrl(string $method): string
    {
        $token = trim((string) config('services.telegram.bot_token'));

        return "https://api.telegram.org/bot{$token}/{$method}";
    }

    /**
     * @param  array<int, array<int, array{text: string, callback_data: string}>>|null  $inlineKeyboard
     */
    public function sendMessage(string $html, ?array $inlineKeyboard = null, ?string $chatId = null): bool
    {
        if (! $this->isConfigured()) {
            return false;
        }

        $payload = [
            'chat_id' => $chatId ?? $this->adminChatId(),
            'text' => $html,
            'parse_mode' => 'HTML',
            'disable_web_page_preview' => true,
        ];

        if ($inlineKeyboard !== null && $inlineKeyboard !== []) {
            $payload['reply_markup'] = [
                'inline_keyboard' => $inlineKeyboard,
            ];
        }

        try {
            Http::acceptJson()
                ->timeout(10)
                ->post($this->apiUrl('sendMessage'), $payload)
                ->throw();

            return true;
        } catch (ConnectionException|RequestException $exception) {
            Log::error('Telegram admin alert delivery failed.', [
                'error' => $exception->getMessage(),
            ]);

            return false;
        }
    }

    public function answerCallbackQuery(string $callbackQueryId, string $text, bool $alert = false): void
    {
        if (! $this->isConfigured()) {
            return;
        }

        try {
            Http::acceptJson()
                ->timeout(10)
                ->post($this->apiUrl('answerCallbackQuery'), [
                    'callback_query_id' => $callbackQueryId,
                    'text' => $text,
                    'show_alert' => $alert,
                ])
                ->throw();
        } catch (ConnectionException|RequestException $exception) {
            Log::error('Telegram answerCallbackQuery failed.', ['error' => $exception->getMessage()]);
        }
    }

    public function editMessageText(string $chatId, int $messageId, string $html): void
    {
        if (! $this->isConfigured()) {
            return;
        }

        try {
            Http::acceptJson()
                ->timeout(10)
                ->post($this->apiUrl('editMessageText'), [
                    'chat_id' => $chatId,
                    'message_id' => $messageId,
                    'text' => $html,
                    'parse_mode' => 'HTML',
                    'disable_web_page_preview' => true,
                ])
                ->throw();
        } catch (ConnectionException|RequestException $exception) {
            Log::error('Telegram editMessageText failed.', ['error' => $exception->getMessage()]);
        }
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    public function getUpdates(int $offset = 0, int $timeout = 25): array
    {
        if (! $this->isConfigured()) {
            return [];
        }

        $response = Http::acceptJson()
            ->timeout($timeout + 10)
            ->get($this->apiUrl('getUpdates'), [
                'offset' => $offset,
                'timeout' => $timeout,
                'allowed_updates' => json_encode(['message', 'callback_query']),
            ])
            ->throw()
            ->json();

        return is_array($response['result'] ?? null) ? $response['result'] : [];
    }

    public function notifyNewReport(Item $item): void
    {
        $item->loadMissing('user:id,name,email');
        $type = strtoupper($item->type);
        $adminUrl = rtrim((string) config('app.url'), '/').'/admin#reports';
        $lines = [
            "<b>[NUBB Lost &amp; Found] New {$type} Report #{$item->id}</b>",
            '<b>Item:</b> '.e($item->name),
            '<b>Category:</b> '.e($item->category).' | <b>Location:</b> '.e($item->location),
            '<b>Date:</b> '.e($item->event_date->format('Y-m-d')),
            '<b>Reporter:</b> '.e($item->user?->name ?? 'Unknown'),
            '<b>Details:</b> '.e(Str::limit($item->description, 220)),
            '<b>Web:</b> '.e($adminUrl),
        ];

        $this->sendMessage(implode("\n", $lines), [
            [
                ['text' => '✅ Approve Report', 'callback_data' => "report:approve:{$item->id}"],
                ['text' => '❌ Reject Report', 'callback_data' => "report:reject:{$item->id}"],
            ],
        ]);
    }

    public function notifyNewClaim(Claim $claim): void
    {
        $claim->loadMissing(['item:id,name', 'user:id,name,email']);
        $adminUrl = rtrim((string) config('app.url'), '/').'/admin#claims';
        $lines = [
            "<b>[NUBB Lost &amp; Found] New Ownership Claim #{$claim->id}</b>",
            '<b>Item:</b> '.e($claim->item?->name ?? 'Unknown'),
            '<b>Claimant:</b> '.e($claim->user?->name ?? 'Unknown'),
            '<b>Explanation:</b> '.e(Str::limit($claim->explanation, 220)),
            '<b>Web:</b> '.e($adminUrl),
        ];

        $this->sendMessage(implode("\n", $lines), [
            [
                ['text' => '✅ Approve Claim', 'callback_data' => "claim:approve:{$claim->id}"],
                ['text' => '❌ Reject Claim', 'callback_data' => "claim:reject:{$claim->id}"],
            ],
        ]);
    }

    public function notifyPostFlagged(PostFlag $flag): void
    {
        $flag->loadMissing(['item:id,name', 'user:id,name,email']);
        $adminUrl = rtrim((string) config('app.url'), '/').'/admin#flags';
        $lines = [
            "<b>[NUBB Lost &amp; Found] Post Flagged #{$flag->id}</b>",
            '<b>Item:</b> '.e($flag->item?->name ?? 'Unknown'),
            '<b>Flagged by:</b> '.e($flag->user?->name ?? 'Unknown'),
            '<b>Reason:</b> '.e(Str::limit($flag->reason, 220)),
            '<b>Web:</b> '.e($adminUrl),
        ];

        $this->sendMessage(implode("\n", $lines), [
            [
                ['text' => '✅ Resolve Flag', 'callback_data' => "flag:resolve:{$flag->id}"],
                ['text' => '🚫 Dismiss Flag', 'callback_data' => "flag:dismiss:{$flag->id}"],
            ],
        ]);
    }
}

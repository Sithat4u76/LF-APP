<?php

namespace App\Services;

use App\Models\Claim;
use App\Models\Item;
use App\Models\PostFlag;
use App\Models\User;
use App\Models\UserNotification;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class TelegramBotService
{
    public function __construct(
        private readonly TelegramAlertService $telegram,
        private readonly FirebasePushService $push,
    ) {}

    /**
     * @param  array<string, mixed>  $update
     */
    public function handleUpdate(array $update): void
    {
        if (! $this->telegram->isConfigured()) {
            return;
        }

        if (isset($update['callback_query']) && is_array($update['callback_query'])) {
            $this->handleCallback($update['callback_query']);

            return;
        }

        if (isset($update['message']) && is_array($update['message'])) {
            $this->handleMessage($update['message']);
        }
    }

    private function isAdminChat(mixed $chatId): bool
    {
        return (string) $chatId !== '' && (string) $chatId === $this->telegram->adminChatId();
    }

    private function reviewer(): ?User
    {
        return User::whereIn('role', ['admin', 'staff'])
            ->whereNotNull('email_verified_at')
            ->orderBy('id')
            ->first();
    }

    private function notifyStudent(int $userId, string $type, string $message): void
    {
        $notification = UserNotification::create([
            'user_id' => $userId,
            'type' => $type,
            'message' => $message,
        ]);
        DB::afterCommit(fn () => $this->push->send($notification));
    }

    /**
     * @param  array<string, mixed>  $message
     */
    private function handleMessage(array $message): void
    {
        $chatId = $message['chat']['id'] ?? null;
        if (! $this->isAdminChat($chatId)) {
            return;
        }

        $text = trim((string) ($message['text'] ?? ''));
        if ($text === '') {
            return;
        }

        $command = strtolower(strtok($text, " \t\n@") ?: '');

        match ($command) {
            '/start', '/help' => $this->sendHelp((string) $chatId),
            '/stats' => $this->sendStats((string) $chatId),
            '/reports' => $this->sendPendingReports((string) $chatId),
            '/claims' => $this->sendPendingClaims((string) $chatId),
            '/returns' => $this->sendReadyReturns((string) $chatId),
            '/flags' => $this->sendPendingFlags((string) $chatId),
            default => null,
        };
    }

    private function sendHelp(string $chatId): void
    {
        $this->telegram->sendMessage(implode("\n", [
            '<b>NUBB Lost &amp; Found — Admin Bot</b>',
            '',
            '/stats — Queue summary counts',
            '/reports — Review pending reports (Approve / Reject)',
            '/claims — Review pending ownership claims',
            '/returns — Mark claimed items as returned',
            '/flags — Resolve or dismiss flagged posts',
        ]), null, $chatId);
    }

    private function sendStats(string $chatId): void
    {
        $pendingReports = Item::where('review_status', 'pending')->count();
        $pendingClaims = Claim::where('status', 'pending')->count();
        $readyReturns = Item::where('item_status', 'claimed')->count();
        $pendingFlags = PostFlag::where('status', 'pending')->count();

        $this->telegram->sendMessage(implode("\n", [
            '<b>NUBB Admin Queue Summary</b>',
            "• Pending reports: <b>{$pendingReports}</b> (/reports)",
            "• Pending claims: <b>{$pendingClaims}</b> (/claims)",
            "• Ready for return: <b>{$readyReturns}</b> (/returns)",
            "• Pending flags: <b>{$pendingFlags}</b> (/flags)",
        ]), null, $chatId);
    }

    private function sendPendingReports(string $chatId): void
    {
        $reports = Item::where('review_status', 'pending')
            ->with('user:id,name')
            ->latest()
            ->limit(5)
            ->get();

        if ($reports->isEmpty()) {
            $this->telegram->sendMessage('✓ No pending reports right now.', null, $chatId);

            return;
        }

        foreach ($reports as $item) {
            $type = strtoupper($item->type);
            $this->telegram->sendMessage(implode("\n", [
                "<b>Pending {$type} Report #{$item->id}</b>",
                '<b>Item:</b> '.e($item->name),
                '<b>Category:</b> '.e($item->category).' | <b>Location:</b> '.e($item->location),
                '<b>Reporter:</b> '.e($item->user?->name ?? 'Unknown'),
                '<b>Details:</b> '.e(Str::limit($item->description, 220)),
            ]), [
                [
                    ['text' => '✅ Approve Report', 'callback_data' => "report:approve:{$item->id}"],
                    ['text' => '❌ Reject Report', 'callback_data' => "report:reject:{$item->id}"],
                ],
            ], $chatId);
        }
    }

    private function sendPendingClaims(string $chatId): void
    {
        $claims = Claim::where('status', 'pending')
            ->with(['item:id,name', 'user:id,name'])
            ->latest()
            ->limit(5)
            ->get();

        if ($claims->isEmpty()) {
            $this->telegram->sendMessage('✓ No pending claims right now.', null, $chatId);

            return;
        }

        foreach ($claims as $claim) {
            $this->telegram->sendMessage(implode("\n", [
                "<b>Pending Ownership Claim #{$claim->id}</b>",
                '<b>Item:</b> '.e($claim->item?->name ?? 'Unknown'),
                '<b>Claimant:</b> '.e($claim->user?->name ?? 'Unknown'),
                '<b>Explanation:</b> '.e(Str::limit($claim->explanation, 220)),
            ]), [
                [
                    ['text' => '✅ Approve Claim', 'callback_data' => "claim:approve:{$claim->id}"],
                    ['text' => '❌ Reject Claim', 'callback_data' => "claim:reject:{$claim->id}"],
                ],
            ], $chatId);
        }
    }

    private function sendReadyReturns(string $chatId): void
    {
        $items = Item::where('item_status', 'claimed')
            ->with('user:id,name')
            ->latest()
            ->limit(5)
            ->get();

        if ($items->isEmpty()) {
            $this->telegram->sendMessage('✓ No claimed items waiting to be returned.', null, $chatId);

            return;
        }

        foreach ($items as $item) {
            $this->telegram->sendMessage(implode("\n", [
                "<b>Ready for Return — Item #{$item->id}</b>",
                '<b>Item:</b> '.e($item->name),
                '<b>Reported by:</b> '.e($item->user?->name ?? 'Unknown'),
            ]), [
                [
                    ['text' => '📦 Mark Returned', 'callback_data' => "return:item:{$item->id}"],
                ],
            ], $chatId);
        }
    }

    private function sendPendingFlags(string $chatId): void
    {
        $flags = PostFlag::where('status', 'pending')
            ->with(['item:id,name', 'user:id,name'])
            ->latest()
            ->limit(5)
            ->get();

        if ($flags->isEmpty()) {
            $this->telegram->sendMessage('✓ No pending flagged posts right now.', null, $chatId);

            return;
        }

        foreach ($flags as $flag) {
            $this->telegram->sendMessage(implode("\n", [
                "<b>Flagged Post #{$flag->id}</b>",
                '<b>Item:</b> '.e($flag->item?->name ?? 'Unknown'),
                '<b>Flagged by:</b> '.e($flag->user?->name ?? 'Unknown'),
                '<b>Reason:</b> '.e(Str::limit($flag->reason, 220)),
            ]), [
                [
                    ['text' => '✅ Resolve Flag', 'callback_data' => "flag:resolve:{$flag->id}"],
                    ['text' => '🚫 Dismiss Flag', 'callback_data' => "flag:dismiss:{$flag->id}"],
                ],
            ], $chatId);
        }
    }

    /**
     * @param  array<string, mixed>  $callback
     */
    private function handleCallback(array $callback): void
    {
        $callbackId = (string) ($callback['id'] ?? '');
        $chatId = $callback['message']['chat']['id'] ?? null;
        $messageId = isset($callback['message']['message_id']) ? (int) $callback['message']['message_id'] : null;
        $originalText = (string) ($callback['message']['text'] ?? '');

        if (! $this->isAdminChat($chatId)) {
            if ($callbackId !== '') {
                $this->telegram->answerCallbackQuery($callbackId, 'Unauthorized chat.', true);
            }

            return;
        }

        $admin = $this->reviewer();
        if ($admin === null) {
            $this->telegram->answerCallbackQuery($callbackId, 'No verified admin account exists in the database.', true);

            return;
        }

        $parts = explode(':', (string) ($callback['data'] ?? ''));
        if (count($parts) !== 3 || ! ctype_digit($parts[2])) {
            $this->telegram->answerCallbackQuery($callbackId, 'Invalid action.', true);

            return;
        }

        [$target, $action, $id] = [$parts[0], $parts[1], (int) $parts[2]];

        $result = match ("{$target}:{$action}") {
            'report:approve' => $this->reviewReport($admin, $id, 'approved'),
            'report:reject' => $this->reviewReport($admin, $id, 'rejected'),
            'claim:approve' => $this->reviewClaim($admin, $id, 'approved'),
            'claim:reject' => $this->reviewClaim($admin, $id, 'rejected'),
            'return:item' => $this->returnItem($id),
            'flag:resolve' => $this->reviewFlag($admin, $id, 'resolved'),
            'flag:dismiss' => $this->reviewFlag($admin, $id, 'dismissed'),
            default => ['ok' => false, 'toast' => 'Unknown action.'],
        };

        $this->telegram->answerCallbackQuery($callbackId, $result['toast'], ! $result['ok']);

        if ($result['ok'] && $messageId !== null) {
            $updated = e($originalText)."\n\n<b>Status:</b> ".e($result['toast']);
            $this->telegram->editMessageText((string) $chatId, $messageId, $updated);
        }
    }

    /**
     * @return array{ok: bool, toast: string}
     */
    private function reviewReport(User $admin, int $itemId, string $status): array
    {
        return DB::transaction(function () use ($admin, $itemId, $status) {
            $item = Item::whereKey($itemId)->lockForUpdate()->first();
            if ($item === null) {
                return ['ok' => false, 'toast' => "Report #{$itemId} not found."];
            }
            if ($item->review_status !== 'pending') {
                return ['ok' => false, 'toast' => "Report #{$itemId} was already {$item->review_status}."];
            }

            $item->review_status = $status;
            $item->review_message = $status === 'rejected' ? 'Rejected by campus reviewer via Telegram.' : null;
            $item->approved_by = $status === 'approved' ? $admin->id : null;
            $item->reviewed_at = now();
            $item->save();

            $this->notifyStudent($item->user_id, 'report_reviewed', 'Your item report has been '.$status.'.');

            return [
                'ok' => true,
                'toast' => $status === 'approved' ? "✅ Report #{$item->id} approved!" : "❌ Report #{$item->id} rejected.",
            ];
        });
    }

    /**
     * @return array{ok: bool, toast: string}
     */
    private function reviewClaim(User $admin, int $claimId, string $status): array
    {
        return DB::transaction(function () use ($admin, $claimId, $status) {
            $claim = Claim::whereKey($claimId)->lockForUpdate()->first();
            if ($claim === null) {
                return ['ok' => false, 'toast' => "Claim #{$claimId} not found."];
            }
            if ($claim->status !== 'pending') {
                return ['ok' => false, 'toast' => "Claim #{$claimId} was already {$claim->status}."];
            }

            $item = Item::whereKey($claim->item_id)->lockForUpdate()->firstOrFail();
            if ($status === 'approved' && ($item->item_status !== 'available' || $item->review_status !== 'approved')) {
                return ['ok' => false, 'toast' => 'Item is no longer available.'];
            }

            $claim->status = $status;
            $claim->review_message = $status === 'rejected' ? 'Rejected by campus reviewer via Telegram.' : null;
            $claim->reviewed_by = $admin->id;
            $claim->reviewed_at = now();
            $claim->save();

            $this->notifyStudent($claim->user_id, 'claim_reviewed', 'Your claim request has been '.$status.'.');

            if ($status === 'approved') {
                $item->item_status = 'claimed';
                $item->save();

                foreach (Claim::where('item_id', $item->id)->where('status', 'pending')->get() as $other) {
                    $other->status = 'rejected';
                    $other->review_message = 'Another claim was approved.';
                    $other->reviewed_by = $admin->id;
                    $other->reviewed_at = now();
                    $other->save();
                    $this->notifyStudent($other->user_id, 'claim_reviewed', 'Your claim request has been rejected.');
                }
            }

            return [
                'ok' => true,
                'toast' => $status === 'approved' ? "✅ Claim #{$claim->id} approved!" : "❌ Claim #{$claim->id} rejected.",
            ];
        });
    }

    /**
     * @return array{ok: bool, toast: string}
     */
    private function returnItem(int $itemId): array
    {
        return DB::transaction(function () use ($itemId) {
            $item = Item::whereKey($itemId)->lockForUpdate()->first();
            if ($item === null) {
                return ['ok' => false, 'toast' => "Item #{$itemId} not found."];
            }
            if ($item->item_status !== 'claimed') {
                return ['ok' => false, 'toast' => "Item #{$itemId} is not in claimed status."];
            }

            $item->item_status = 'returned';
            $item->save();

            $this->notifyStudent($item->user_id, 'item_returned', 'Your found item has been marked as returned.');

            return ['ok' => true, 'toast' => "📦 Item #{$item->id} marked as returned!"];
        });
    }

    /**
     * @return array{ok: bool, toast: string}
     */
    private function reviewFlag(User $admin, int $flagId, string $status): array
    {
        return DB::transaction(function () use ($admin, $flagId, $status) {
            $flag = PostFlag::whereKey($flagId)->lockForUpdate()->first();
            if ($flag === null) {
                return ['ok' => false, 'toast' => "Flag #{$flagId} not found."];
            }
            if ($flag->status !== 'pending') {
                return ['ok' => false, 'toast' => "Flag #{$flagId} was already {$flag->status}."];
            }

            $flag->status = $status;
            $flag->reviewed_by = $admin->id;
            $flag->reviewed_at = now();
            $flag->save();

            return [
                'ok' => true,
                'toast' => $status === 'resolved' ? "✅ Flag #{$flag->id} resolved." : "🚫 Flag #{$flag->id} dismissed.",
            ];
        });
    }
}

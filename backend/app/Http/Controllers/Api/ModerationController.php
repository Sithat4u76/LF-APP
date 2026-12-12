<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Claim;
use App\Models\Item;
use App\Models\PostFlag;
use App\Models\UserNotification;
use App\Services\FirebasePushService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ModerationController extends Controller
{
    private function admin(Request $r): void
    {
        abort_unless($r->user()->canReview(), 403);
    }

    private function notify(int $userId, string $type, string $message): void
    {
        $notification = UserNotification::create(['user_id' => $userId, 'type' => $type, 'message' => $message]);
        DB::afterCommit(fn () => app(FirebasePushService::class)->send($notification));
    }

    public function reports(Request $r)
    {
        $this->admin($r);

        return response()->json(Item::where('review_status', 'pending')->with(['images:id,item_id', 'user:id,name'])->latest()->paginate(20));
    }

    public function reviewReport(Request $r, Item $item)
    {
        $this->admin($r);
        $v = $r->validate(['status' => 'required|in:approved,rejected', 'message' => 'nullable|string|max:1000']);
        DB::transaction(function () use ($r, $item, $v) {
            $item = Item::whereKey($item->id)->lockForUpdate()->firstOrFail();
            if ($item->review_status !== 'pending') {
                throw ValidationException::withMessages(['status' => ['Report has already been reviewed.']]);
            }
            $item->review_status = $v['status'];
            $item->review_message = $v['message'] ?? null;
            $item->approved_by = $v['status'] === 'approved' ? $r->user()->id : null;
            $item->reviewed_at = now();
            $item->save();
            $this->notify($item->user_id, 'report_reviewed', 'Your item report has been '.$v['status'].'.');
        });

        return response()->json($item->fresh());
    }

    public function claims(Request $r)
    {
        $this->admin($r);

        return response()->json(Claim::where('status', 'pending')->with(['item', 'evidence:id,claim_id', 'user:id,name'])->latest()->paginate(20));
    }

    public function reviewClaim(Request $r, Claim $claim)
    {
        $this->admin($r);
        $v = $r->validate(['status' => 'required|in:approved,rejected', 'message' => 'required_if:status,rejected|nullable|string|max:1000']);
        DB::transaction(function () use ($r, $claim, $v) {
            $item = Item::whereKey($claim->item_id)->lockForUpdate()->firstOrFail();
            $claim = Claim::whereKey($claim->id)->lockForUpdate()->firstOrFail();
            if ($claim->status !== 'pending') {
                throw ValidationException::withMessages(['status' => ['Claim has already been reviewed.']]);
            }
            if ($v['status'] === 'approved' && ($item->item_status !== 'available' || $item->review_status !== 'approved')) {
                throw ValidationException::withMessages(['status' => ['Item is not available.']]);
            }
            $claim->status = $v['status'];
            $claim->review_message = $v['message'] ?? null;
            $claim->reviewed_by = $r->user()->id;
            $claim->reviewed_at = now();
            $claim->save();
            $this->notify($claim->user_id, 'claim_reviewed', 'Your claim request has been '.$v['status'].'.');
            if ($v['status'] === 'approved') {
                $item->item_status = 'claimed';
                $item->save();
                foreach (Claim::where('item_id', $item->id)->where('status', 'pending')->get() as $other) {
                    $other->status = 'rejected';
                    $other->review_message = 'Another claim was approved.';
                    $other->reviewed_by = $r->user()->id;
                    $other->reviewed_at = now();
                    $other->save();
                    $this->notify($other->user_id, 'claim_reviewed', 'Your claim request has been rejected.');
                }
            }
        });

        return response()->json($claim->fresh());
    }

    public function returnItem(Request $r, Item $item)
    {
        $this->admin($r);
        DB::transaction(function () use ($item) {
            $item = Item::whereKey($item->id)->lockForUpdate()->firstOrFail();
            if ($item->item_status !== 'claimed') {
                throw ValidationException::withMessages(['status' => ['Only claimed items can be marked returned.']]);
            }$item->item_status = 'returned';
            $item->save();
            $this->notify($item->user_id, 'item_returned', 'Your found item has been marked as returned.');
        });

        return response()->json($item->fresh());
    }

    public function flags(Request $r)
    {
        $this->admin($r);

        return response()->json(PostFlag::with(['item:id,name', 'user:id,name', 'reviewer:id,name'])->latest()->paginate(20));
    }

    public function reviewFlag(Request $r, PostFlag $flag)
    {
        $this->admin($r);
        $v = $r->validate(['status' => 'required|in:resolved,dismissed']);

        DB::transaction(function () use ($r, $flag, $v) {
            $flag = PostFlag::whereKey($flag->id)->lockForUpdate()->firstOrFail();
            if ($flag->status !== 'pending') {
                throw ValidationException::withMessages(['status' => ['Flag has already been reviewed.']]);
            }
            $flag->status = $v['status'];
            $flag->reviewed_by = $r->user()->id;
            $flag->reviewed_at = now();
            $flag->save();
        });

        return response()->json($flag->fresh());
    }
}

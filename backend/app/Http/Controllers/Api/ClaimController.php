<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Claim;
use App\Models\ClaimEvidence;
use App\Models\Item;
use App\Services\TelegramAlertService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class ClaimController extends Controller
{
    public function store(Request $request, Item $item)
    {
        abort_unless($item->type === 'found' && $item->review_status === 'approved' && $item->item_status === 'available', 404);
        if ($item->user_id === $request->user()->id) {
            throw ValidationException::withMessages(['item' => ['You cannot claim your own item.']]);
        }
        $v = $request->validate(['explanation' => 'required|string|max:5000', 'additional_details' => 'nullable|string|max:5000', 'evidence' => 'sometimes|array|max:4', 'evidence.*' => 'required|image|mimes:jpg,jpeg,png,webp|max:5120']);
        $claim = DB::transaction(function () use ($request, $item, $v) {
            $item = Item::whereKey($item->id)->lockForUpdate()->firstOrFail();
            if ($item->item_status !== 'available') {
                throw ValidationException::withMessages(['item' => ['This item is no longer available.']]);
            }
            if (Claim::where('item_id', $item->id)->where('user_id', $request->user()->id)->where('status', 'pending')->exists()) {
                throw ValidationException::withMessages(['item' => ['You already have a pending claim.']]);
            }
            $claim = new Claim(collect($v)->except('evidence')->all());
            $claim->item_id = $item->id;
            $claim->user_id = $request->user()->id;
            $claim->save();
            foreach ($request->file('evidence', []) as $file) {
                $claim->evidence()->create(['path' => $file->store('claim-evidence', 'local')]);
            }
            DB::afterCommit(fn () => app(TelegramAlertService::class)->notifyNewClaim($claim));

            return $claim;
        });

        return response()->json($claim->fresh()->load(['item', 'evidence:id,claim_id']), 201);
    }

    public function index(Request $request)
    {
        return response()->json(Claim::where('user_id', $request->user()->id)->with(['item', 'evidence:id,claim_id'])->latest()->paginate(20));
    }

    public function show(Request $request, Claim $claim)
    {
        abort_unless($claim->user_id === $request->user()->id || $request->user()->canReview(), 404);

        return response()->json($claim->load(['item', 'evidence:id,claim_id']));
    }

    public function evidence(Request $request, Claim $claim, ClaimEvidence $evidence)
    {
        abort_unless(($claim->user_id === $request->user()->id || $request->user()->canReview()) && $evidence->claim_id === $claim->id, 404);
        abort_unless(Storage::disk('local')->exists($evidence->path), 404);

        return Storage::disk('local')->download($evidence->path, null, ['Cache-Control' => 'private, no-store']);
    }
}

<?php

namespace App\Http\Controllers;

use App\Http\Controllers\Api\ModerationController;
use App\Models\Claim;
use App\Models\ClaimEvidence;
use App\Models\Item;
use App\Models\ItemImage;
use App\Models\PostFlag;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class AdminWebController extends Controller
{
    public function loginForm()
    {
        return view('admin.login');
    }

    public function login(Request $r)
    {
        $v = $r->validate(['email' => 'required|email', 'password' => 'required|string']);
        $v['email'] = strtolower(trim($v['email']));
        if (! Auth::attempt($v) || ! $r->user()->canReview() || ! $r->user()->hasVerifiedEmail()) {
            Auth::logout();
            $r->session()->invalidate();
            $r->session()->regenerateToken();
            throw ValidationException::withMessages(['email' => ['Invalid credentials or not an authorized verified reviewer.']]);
        }
        $r->session()->regenerate();

        return redirect()->intended(route('admin.dashboard'));
    }

    public function logout(Request $r)
    {
        Auth::logout();
        $r->session()->invalidate();
        $r->session()->regenerateToken();

        return redirect()->route('login');
    }

    public function dashboard()
    {
        return view('admin.dashboard', [
            'reports' => Item::where('review_status', 'pending')->with(['user', 'images'])->latest()->paginate(10, ['*'], 'reports_page'),
            'claims' => Claim::where('status', 'pending')->with(['item', 'user', 'evidence'])->latest()->paginate(10, ['*'], 'claims_page'),
            'returns' => Item::where('item_status', 'claimed')->with('user')->latest()->paginate(10, ['*'], 'returns_page'),
            'flags' => PostFlag::with(['item', 'user', 'reviewer'])->latest()->paginate(10, ['*'], 'flags_page'),
        ]);
    }

    public function reviewReport(Request $r, Item $item, ModerationController $moderator)
    {
        $moderator->reviewReport($r, $item);

        return back()->with('status', 'Report reviewed.');
    }

    public function reviewClaim(Request $r, Claim $claim, ModerationController $moderator)
    {
        $moderator->reviewClaim($r, $claim);

        return back()->with('status', 'Claim reviewed.');
    }

    public function returnItem(Request $r, Item $item, ModerationController $moderator)
    {
        $moderator->returnItem($r, $item);

        return back()->with('status', 'Item marked as returned.');
    }

    public function reviewFlag(Request $r, PostFlag $flag, ModerationController $moderator)
    {
        $moderator->reviewFlag($r, $flag);

        return back()->with('status', 'Flag reviewed.');
    }

    public function image(Item $item, ItemImage $image)
    {
        abort_unless($image->item_id === $item->id && Storage::disk('local')->exists($image->path), 404);

        return Storage::disk('local')->response($image->path, null, ['Cache-Control' => 'private, no-store']);
    }

    public function evidence(Claim $claim, ClaimEvidence $evidence)
    {
        abort_unless($evidence->claim_id === $claim->id && Storage::disk('local')->exists($evidence->path), 404);

        return Storage::disk('local')->download($evidence->path, null, ['Cache-Control' => 'private, no-store']);
    }
}

<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Item;
use App\Models\ItemImage;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

class ItemController extends Controller
{
    const CATEGORIES = ['electronics', 'documents', 'bags', 'accessories', 'keys', 'books', 'other'];

    const LOCATIONS = ['library', 'lab', 'mainBuilding', 'cafeteria', 'parking', 'classroom'];

    public function index(Request $request)
    {
        $v = $request->validate(['q' => 'nullable|string|max:100', 'type' => 'nullable|in:lost,found', 'category' => ['nullable', Rule::in(self::CATEGORIES)], 'location' => ['nullable', Rule::in(self::LOCATIONS)], 'from' => 'nullable|date_format:Y-m-d', 'to' => 'nullable|date_format:Y-m-d|after_or_equal:from', 'sort' => 'nullable|in:newest,oldest,az', 'page' => 'nullable|integer|min:1']);
        $query = Item::query()->where('review_status', 'approved')->with(['images:id,item_id', 'user:id,name']);
        foreach (['type', 'category', 'location'] as $key) {
            if (! empty($v[$key])) {
                $query->where($key, $v[$key]);
            }
        }
        if (! empty($v['q'])) {
            $term = str_replace(['\\', '%', '_'], ['\\\\', '\\%', '\\_'], $v['q']);
            $query->where('name', 'like', '%'.$term.'%');
        }
        if (! empty($v['from'])) {
            $query->whereDate('event_date', '>=', $v['from']);
        }
        if (! empty($v['to'])) {
            $query->whereDate('event_date', '<=', $v['to']);
        }
        match ($v['sort'] ?? 'newest') {
            'oldest' => $query->orderBy('event_date'), 'az' => $query->orderBy('name'), default => $query->orderByDesc('event_date')
        };

        return response()->json($query->orderBy('id')->paginate(20));
    }

    public function show(Item $item)
    {
        abort_unless($item->review_status === 'approved', 404);

        return response()->json($item->load(['images:id,item_id', 'user:id,name']));
    }

    public function store(Request $request)
    {
        $v = $request->validate(['name' => 'required|string|max:150', 'type' => 'required|in:lost,found', 'category' => ['required', Rule::in(self::CATEGORIES)], 'location' => ['required', Rule::in(self::LOCATIONS)], 'event_date' => 'required|date_format:Y-m-d|before_or_equal:today', 'description' => 'required|string|max:5000', 'images' => 'sometimes|array|max:4', 'images.*' => 'required|image|mimes:jpg,jpeg,png,webp|max:5120']);
        $item = DB::transaction(function () use ($request, $v) {
            $item = new Item(collect($v)->except('images')->all());
            $item->user_id = $request->user()->id;
            $item->save();
            foreach ($request->file('images', []) as $file) {
                $item->images()->create(['path' => $file->store('items', 'local')]);
            }

            return $item;
        });

        return response()->json($item->fresh()->load('images:id,item_id'), 201);
    }

    public function mine(Request $request)
    {
        return response()->json(Item::where('user_id', $request->user()->id)->with('images:id,item_id')->latest()->paginate(20));
    }

    public function myShow(Request $request, Item $item)
    {
        abort_unless($item->user_id === $request->user()->id, 404);

        return response()->json($item->load('images:id,item_id'));
    }

    public function image(Request $request, Item $item, ItemImage $image)
    {
        abort_unless($image->item_id === $item->id && ($item->review_status === 'approved' || $item->user_id === $request->user()->id || $request->user()->role === 'admin'), 404);
        abort_unless(Storage::disk('local')->exists($image->path), 404);

        return Storage::disk('local')->response($image->path);
    }

    public function flag(Request $request, Item $item)
    {
        abort_unless($item->review_status === 'approved', 404);
        $v = $request->validate(['reason' => 'required|string|max:500']);
        DB::table('post_flags')->insert(['user_id' => $request->user()->id, 'item_id' => $item->id, 'reason' => $v['reason'], 'created_at' => now(), 'updated_at' => now()]);

        return response()->json(['message' => 'Post reported for review.'], 201);
    }
}

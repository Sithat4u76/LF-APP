<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Item extends Model
{
    protected $fillable = ['name', 'type', 'category', 'location', 'event_date', 'description'];

    protected static function booted(): void
    {
        static::saving(function (Item $item) {
            $item->category_id = Category::where('slug', $item->category)->firstOrFail()->id;
            $item->location_id = Location::where('slug', $item->location)->firstOrFail()->id;
        });
    }

    protected function casts(): array
    {
        return ['event_date' => 'date:Y-m-d', 'reviewed_at' => 'datetime'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function images(): HasMany
    {
        return $this->hasMany(ItemImage::class);
    }

    public function claims(): HasMany
    {
        return $this->hasMany(Claim::class);
    }

    public function categoryLookup(): BelongsTo
    {
        return $this->belongsTo(Category::class, 'category_id');
    }

    public function locationLookup(): BelongsTo
    {
        return $this->belongsTo(Location::class, 'location_id');
    }

    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'approved_by');
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Product extends Model
{
    protected $fillable = [
        'name',
        'description',
        'image_url',
        'original_price',
        'discounted_price',
        'type',
        'user_id',
    ];

    protected $casts = [
        'original_price' => 'decimal:2',
        'discounted_price' => 'decimal:2',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function getHasDiscountAttribute(): bool
    {
        return $this->discounted_price !== null && $this->discounted_price < $this->original_price;
    }

    public function getDiscountPercentageAttribute(): float
    {
        if (!$this->has_discount) {
            return 0;
        }

        return round((($this->original_price - $this->discounted_price) / $this->original_price) * 100, 2);
    }
}

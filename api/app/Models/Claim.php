<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Claim extends Model
{
    protected $fillable = [
        'user_id',
        'merchant_id',
        'points',
        'plastic_count',
        'co2_kg',
    ];

    protected function casts(): array
    {
        return [
            'points' => 'integer',
            'plastic_count' => 'integer',
            'co2_kg' => 'float',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function merchant(): BelongsTo
    {
        return $this->belongsTo(Merchant::class);
    }
}

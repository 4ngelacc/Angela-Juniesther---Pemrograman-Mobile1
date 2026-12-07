<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Reward extends Model
{
    protected $fillable = [
        'type', 'title', 'outlet', 'cost',
        'ticket_label', 'ticket_value', 'ticket_title', 'detail_title',
        'description', 'offer_until', 'voucher_until', 'is_active',
    ];

    protected function casts(): array
    {
        return [
            'cost' => 'integer',
            'offer_until' => 'date',
            'voucher_until' => 'date',
            'is_active' => 'boolean',
        ];
    }

    public function vouchers(): HasMany
    {
        return $this->hasMany(UserVoucher::class);
    }

    /** Reward yang aktif dan masa penawarannya belum lewat. */
    public function scopeAvailable(Builder $query): Builder
    {
        return $query->where('is_active', true)
            ->where('offer_until', '>=', now()->toDateString());
    }

    public function isOfferOpen(): bool
    {
        return $this->is_active
            && ! $this->offer_until->copy()->endOfDay()->isPast();
    }
}

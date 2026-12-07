<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class UserVoucher extends Model
{
    protected $fillable = [
        'user_id', 'reward_id', 'code', 'cost', 'valid_until', 'used_at',
    ];

    protected function casts(): array
    {
        return [
            'cost' => 'integer',
            'valid_until' => 'date',
            'used_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function reward(): BelongsTo
    {
        return $this->belongsTo(Reward::class);
    }

    public function isUsed(): bool
    {
        return $this->used_at !== null;
    }

    /** Belum dipakai tapi masa berlakunya sudah lewat. */
    public function isExpired(): bool
    {
        return ! $this->isUsed()
            && $this->valid_until->copy()->endOfDay()->isPast();
    }

    /** "used" | "expired" | "active" */
    public function getStatusAttribute(): string
    {
        if ($this->isUsed()) {
            return 'used';
        }

        return $this->isExpired() ? 'expired' : 'active';
    }

    /** Belum dipakai dan belum kedaluwarsa. */
    public function scopeActive(Builder $query): Builder
    {
        return $query->whereNull('used_at')
            ->where('valid_until', '>=', now()->toDateString());
    }

    public function scopeUsed(Builder $query): Builder
    {
        return $query->whereNotNull('used_at');
    }

    public function scopeExpired(Builder $query): Builder
    {
        return $query->whereNull('used_at')
            ->where('valid_until', '<', now()->toDateString());
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

class Merchant extends Model
{
    protected $fillable = [
        'code', 'name', 'category', 'points', 'distance_km', 'address',
        'promo_label', 'promo_title', 'promo_desc', 'is_active',
    ];

    protected function casts(): array
    {
        return [
            'points' => 'integer',
            'distance_km' => 'float',
            'is_active' => 'boolean',
        ];
    }

    public function hours(): HasMany
    {
        return $this->hasMany(MerchantHour::class)->orderBy('sort');
    }

    public function terms(): HasMany
    {
        return $this->hasMany(MerchantTerm::class)->orderBy('sort');
    }

    public function favorites(): HasMany
    {
        return $this->hasMany(FavoriteMerchant::class);
    }

    /** Jam operasional untuk hari pada $at (default: sekarang). */
    public function hoursFor(?Carbon $at = null): ?MerchantHour
    {
        $day = ($at ?? now())->dayOfWeekIso;

        return $this->hours->first(fn (MerchantHour $h) => in_array($day, $h->days, true));
    }

    public function isOpenAt(?Carbon $at = null): bool
    {
        $at ??= now();
        $hours = $this->hoursFor($at);
        if (! $hours) {
            return false;
        }

        $now = $at->hour + $at->minute / 60;

        return $now >= $hours->open_hour && $now < $hours->close_hour;
    }
}

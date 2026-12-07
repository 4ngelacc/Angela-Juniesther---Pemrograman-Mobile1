<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Catatan: kode QR (`code`) SENGAJA tidak ikut di response. Kalau kode dikirim ke
 * aplikasi, siapa pun bisa klaim tanpa datang ke outlet. Kode hanya dicek di server
 * saat klaim.
 */
class MerchantResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $today = $this->hoursFor();

        return [
            'id' => $this->id,
            'name' => $this->name,
            'category' => $this->category,
            'points' => $this->points,
            'distance_km' => $this->distance_km,
            'distance_text' => number_format($this->distance_km, 1, ',', '') . ' km',
            'address' => $this->address,
            'promo' => [
                'label' => $this->promo_label,
                'title' => $this->promo_title,
                'description' => $this->promo_desc,
            ],
            'is_open' => $this->isOpenAt(),
            'today_hours' => $today?->range,
            'hours' => $this->hours->map(fn ($h) => [
                'label' => $h->label,
                'range' => $h->range,
            ])->values(),
            'terms' => $this->terms->pluck('body')->values(),
            'is_favorite' => (bool) ($this->is_favorite ?? false),
        ];
    }
}

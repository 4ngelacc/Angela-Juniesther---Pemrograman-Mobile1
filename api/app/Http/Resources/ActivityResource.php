<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Satu baris aktivitas: klaim di outlet atau tukar voucher (resource-nya berupa array). */
class ActivityResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $a = $this->resource;

        return [
            'type' => $a['type'],                    // "claim" | "voucher"
            'title' => $a['title'],
            'outlet' => $a['outlet'],
            'points' => $a['points'],                // klaim = positif, tukar voucher = negatif
            'plastic_count' => $a['plastic_count'],
            'co2_kg' => $a['co2_kg'],
            'time' => $a['time']->toIso8601String(),
        ];
    }
}

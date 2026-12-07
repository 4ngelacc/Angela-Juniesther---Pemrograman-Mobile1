<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Data untuk halaman Hasil Klaim. */
class ClaimResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'merchant' => [
                'id' => $this->merchant->id,
                'name' => $this->merchant->name,
                'category' => $this->merchant->category,
            ],
            'points' => $this->points,
            'plastic_count' => $this->plastic_count,
            'co2_kg' => $this->co2_kg,
            'claimed_at' => $this->created_at->toIso8601String(),
        ];
    }
}

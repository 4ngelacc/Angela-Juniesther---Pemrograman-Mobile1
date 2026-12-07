<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class RewardResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'type' => $this->type,                   // discount | free | voucher
            'title' => $this->title,
            'outlet' => $this->outlet,
            'cost' => $this->cost,
            'ticket_label' => $this->ticket_label,
            'ticket_value' => $this->ticket_value,
            'ticket_title' => $this->ticket_title,
            'detail_title' => $this->detail_title,
            'description' => $this->description,
            'terms' => [
                'Tidak dapat digabung promo lain',
                'Sekali pakai per kode',
                "Berlaku di outlet {$this->outlet}",
            ],
            'offer_until' => $this->offer_until->toDateString(),
            'voucher_until' => $this->voucher_until->toDateString(),
            // hanya muncul kalau controller mengisinya (poin user cukup atau tidak)
            'affordable' => $this->when($this->affordable !== null, fn () => (bool) $this->affordable),
        ];
    }
}

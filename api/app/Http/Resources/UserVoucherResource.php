<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserVoucherResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'code' => $this->code,                           // kode unik + isi QR
            'status' => $this->status,                       // active | used | expired
            'is_used' => $this->isUsed(),
            'is_expired' => $this->isExpired(),
            'cost' => $this->cost,
            'bought_at' => $this->created_at->toIso8601String(),
            'valid_until' => $this->valid_until->toDateString(),
            'used_at' => $this->used_at?->toIso8601String(),
            'reward' => $this->reward ? new RewardResource($this->reward) : null,
        ];
    }
}

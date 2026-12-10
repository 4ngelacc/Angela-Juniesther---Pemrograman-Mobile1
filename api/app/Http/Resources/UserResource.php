<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'phone' => $this->phone,
            'avatar_id' => $this->avatar_id,
            'photo_url' => $this->photo_path ? asset('storage/' . $this->photo_path) : null,
            'points' => $this->points,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}

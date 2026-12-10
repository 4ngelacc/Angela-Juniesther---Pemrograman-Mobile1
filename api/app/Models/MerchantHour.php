<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class MerchantHour extends Model
{
    protected $fillable = ['merchant_id', 'label', 'days', 'open_hour', 'close_hour', 'sort'];

    protected function casts(): array
    {
        return [
            'days' => 'array',
            'open_hour' => 'integer',
            'close_hour' => 'integer',
        ];
    }

    /** "07.00 - 22.00" */
    public function getRangeAttribute(): string
    {
        return sprintf('%02d.00 - %02d.00', $this->open_hour, $this->close_hour);
    }

    public function merchant(): BelongsTo
    {
        return $this->belongsTo(Merchant::class);
    }
}

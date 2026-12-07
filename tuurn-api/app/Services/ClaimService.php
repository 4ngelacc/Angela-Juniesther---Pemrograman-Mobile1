<?php

namespace App\Services;

use App\Models\Merchant;
use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

class ClaimService
{
    /** Syarat "1 klaim per pengguna setiap 4 jam" (kClaimCooldown di Flutter). */
    public const COOLDOWN_HOURS = 4;

    /** Waktu klaim terakhir user di merchant ini, atau null kalau belum pernah. */
    public function lastClaimAt(User $user, Merchant $merchant): ?Carbon
    {
        // TODO: hapus Schema::hasTable setelah tabel `claims` dibuat (fitur Klaim).
        // Tabel claims harus punya kolom user_id, merchant_id, dan created_at.
        if (! Schema::hasTable('claims')) {
            return null;
        }

        $last = DB::table('claims')
            ->where('user_id', $user->id)
            ->where('merchant_id', $merchant->id)
            ->max('created_at');

        return $last ? Carbon::parse($last) : null;
    }

    /** Sisa detik cooldown. 0 = sudah bisa klaim. */
    public function cooldownSecondsLeft(User $user, Merchant $merchant): int
    {
        $last = $this->lastClaimAt($user, $merchant);
        if (! $last) {
            return 0;
        }

        $readyAt = $last->copy()->addHours(self::COOLDOWN_HOURS);

        return $readyAt->isFuture() ? (int) now()->diffInSeconds($readyAt, true) : 0;
    }

    /** Status klaim untuk halaman Detail Merchant (kondisi A / B). */
    public function statusFor(User $user, Merchant $merchant): array
    {
        $left = $this->cooldownSecondsLeft($user, $merchant);

        return [
            'can_claim' => $left === 0,
            'cooldown_seconds_left' => $left,
            'available_at' => $left > 0 ? now()->addSeconds($left)->toIso8601String() : null,
            'cooldown_hours' => self::COOLDOWN_HOURS,
        ];
    }
}

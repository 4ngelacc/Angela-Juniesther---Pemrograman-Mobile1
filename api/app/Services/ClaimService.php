<?php

namespace App\Services;

use App\Exceptions\ClaimException;
use App\Models\Claim;
use App\Models\Merchant;
use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class ClaimService
{
    /** Syarat "1 klaim per pengguna setiap 4 jam" (kClaimCooldown di Flutter). */
    public const COOLDOWN_HOURS = 4;

    /** Estimasi CO2 (kg) per 1 kemasan plastik yang dicegah (kCo2PerPiece di Flutter). */
    public const CO2_PER_PIECE = 0.05;

    public function __construct(private PointService $points)
    {
    }

    /**
     * Klaim lewat kode (isi QR atau kode manual).
     *
     * @throws ClaimException kode tidak terdaftar / masih cooldown
     * @return array{claim: Claim, total_points: int}
     */
    public function claim(User $user, string $rawCode): array
    {
        // Tidak peka huruf besar-kecil, tapi isinya harus sama persis.
        $code = strtoupper(trim($rawCode));

        $merchant = Merchant::query()
            ->where('is_active', true)
            ->whereRaw('UPPER(code) = ?', [$code])
            ->first();

        if (! $merchant) {
            throw ClaimException::invalidCode();
        }

        return DB::transaction(function () use ($user, $merchant) {
            // Kunci baris user supaya dua request bersamaan tidak bisa
            // sama-sama lolos cek cooldown.
            User::whereKey($user->id)->lockForUpdate()->first();

            $left = $this->cooldownSecondsLeft($user, $merchant);
            if ($left > 0) {
                throw ClaimException::cooldown($left);
            }

            $plastic = 1;

            $claim = Claim::create([
                'user_id' => $user->id,
                'merchant_id' => $merchant->id,
                'points' => $merchant->points,   // Roti'O +10, lainnya +25
                'plastic_count' => $plastic,
                'co2_kg' => round($plastic * self::CO2_PER_PIECE, 2),
            ]);

            $this->points->add($user, 'claim', $merchant->points, "Klaim di {$merchant->name}");

            return [
                'claim' => $claim->load('merchant'),
                'total_points' => $user->points,
            ];
        });
    }

    /** Waktu klaim terakhir user di merchant ini, atau null kalau belum pernah. */
    public function lastClaimAt(User $user, Merchant $merchant): ?Carbon
    {
        $last = Claim::query()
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

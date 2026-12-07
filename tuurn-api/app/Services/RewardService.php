<?php

namespace App\Services;

use App\Exceptions\RewardException;
use App\Models\Reward;
use App\Models\User;
use App\Models\UserVoucher;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

class RewardService
{
    public function __construct(private PointService $points)
    {
    }

    /** Katalog reward yang masih bisa ditukar, bisa difilter per type. */
    public function catalog(?string $type = null): Collection
    {
        return Reward::available()
            ->when($type, fn ($q) => $q->where('type', $type))
            ->orderBy('id')
            ->get();
    }

    /** Jumlah reward yang poinnya cukup (angka "24 reward"). */
    public function affordableCount(int $points): int
    {
        return Reward::available()->where('cost', '<=', $points)->count();
    }

    /**
     * Rekomendasi untuk Home (sama dengan recommendedFor di Flutter):
     * yang poinnya cukup dulu (urut id), lalu yang termurah.
     */
    public function recommended(int $points, int $count = 3): Collection
    {
        return Reward::available()->orderBy('id')->get()
            ->sort(function (Reward $a, Reward $b) use ($points) {
                $aOk = $a->cost <= $points ? 0 : 1;
                $bOk = $b->cost <= $points ? 0 : 1;

                if ($aOk !== $bOk) {
                    return $aOk <=> $bOk;
                }

                return $aOk === 0 ? $a->id <=> $b->id : $a->cost <=> $b->cost;
            })
            ->take($count)
            ->values();
    }

    /**
     * Tukar reward dengan poin. Poin dikurangi dan voucher dibuat dalam satu
     * transaksi, jadi tidak mungkin salah satunya saja yang tersimpan.
     *
     * @throws RewardException
     */
    public function purchase(User $user, int $rewardId): UserVoucher
    {
        return DB::transaction(function () use ($user, $rewardId) {
            // Kunci baris user supaya dua penukaran bersamaan tidak bisa
            // sama-sama lolos cek poin.
            User::whereKey($user->id)->lockForUpdate()->first();

            $reward = Reward::where('is_active', true)->find($rewardId);

            if (! $reward) {
                throw RewardException::notFound();
            }
            if (! $reward->isOfferOpen()) {
                throw RewardException::offerEnded();
            }

            $points = $user->points;
            if ($points < $reward->cost) {
                throw RewardException::insufficientPoints($reward->cost - $points, $points);
            }

            $voucher = UserVoucher::create([
                'user_id' => $user->id,
                'reward_id' => $reward->id,
                'code' => $this->newCode(),
                'cost' => $reward->cost,
                'valid_until' => $reward->voucher_until,
            ]);

            // Muncul di riwayat aktivitas: "Tukar voucher Diskon 15% Fore" (-300)
            $this->points->add(
                $user,
                'voucher',
                -$reward->cost,
                "Tukar voucher {$reward->title} {$reward->outlet}"
            );

            return $voucher->load('reward');
        });
    }

    /**
     * Tandai voucher sudah dipakai di kasir.
     *
     * @throws RewardException sudah dipakai / kedaluwarsa / salah outlet
     */
    public function useVoucher(UserVoucher $voucher, ?string $outlet = null): UserVoucher
    {
        return DB::transaction(function () use ($voucher, $outlet) {
            // Kunci baris voucher supaya tidak bisa dipakai dua kali bersamaan
            $v = UserVoucher::with('reward')->whereKey($voucher->id)->lockForUpdate()->first();

            if ($v->isUsed()) {
                throw RewardException::voucherUsed();
            }
            if ($v->isExpired()) {
                throw RewardException::voucherExpired();
            }
            if ($outlet !== null && strcasecmp(trim($outlet), $v->reward->outlet) !== 0) {
                throw RewardException::wrongOutlet();
            }

            $v->used_at = now();
            $v->save();

            return $v;
        });
    }

    /** Kode unik format GP-XXXX-XXXX (tanpa huruf/angka yang mirip: I, O, 0, 1). */
    private function newCode(): string
    {
        $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        $max = strlen($chars) - 1;

        $part = function () use ($chars, $max): string {
            $out = '';
            for ($i = 0; $i < 4; $i++) {
                $out .= $chars[random_int(0, $max)];
            }

            return $out;
        };

        do {
            $code = 'GP-' . $part() . '-' . $part();
        } while (UserVoucher::where('code', $code)->exists());

        return $code;
    }
}

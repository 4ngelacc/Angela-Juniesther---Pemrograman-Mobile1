<?php

namespace App\Services;

use App\Models\PointTransaction;
use App\Models\User;

class PointService
{
    /** Poin awal dari pendaftaran (kWelcomePoints di Flutter). */
    public const WELCOME_POINTS = 25;

    /** Catat perubahan poin. Positif = masuk, negatif = keluar. */
    public function add(User $user, string $type, int $points, ?string $description = null): PointTransaction
    {
        return $user->pointTransactions()->create([
            'type' => $type,
            'points' => $points,
            'description' => $description,
        ]);
    }

    public function giveWelcomeBonus(User $user): PointTransaction
    {
        return $this->add($user, 'welcome', self::WELCOME_POINTS, 'Bonus pendaftaran');
    }
}

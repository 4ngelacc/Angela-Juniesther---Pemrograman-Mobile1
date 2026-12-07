<?php

namespace App\Exceptions;

use App\Support\ApiResponse;
use Exception;
use Illuminate\Http\JsonResponse;

/**
 * Error bisnis di fitur Reward & Voucher. Laravel otomatis memakai render() di bawah,
 * jadi controller tidak perlu try/catch.
 */
class RewardException extends Exception
{
    public function __construct(
        string $message,
        public readonly string $errorCode,
        public readonly int $status,
        public readonly array $extra = [],
    ) {
        parent::__construct($message);
    }

    public function render(): JsonResponse
    {
        return ApiResponse::error($this->getMessage(), $this->status, ['code' => $this->errorCode] + $this->extra);
    }

    public static function notFound(): self
    {
        return new self('Reward tidak ditemukan', 'reward_not_found', 404);
    }

    public static function offerEnded(): self
    {
        return new self('Penawaran reward ini sudah berakhir', 'offer_ended', 422);
    }

    public static function insufficientPoints(int $needed, int $points): self
    {
        return new self(
            'Poin kamu belum cukup. Butuh ' . number_format($needed, 0, ',', '.') . ' poin lagi.',
            'insufficient_points',
            422,
            ['points' => $points, 'points_needed' => $needed],
        );
    }

    public static function voucherNotFound(): self
    {
        return new self('Voucher tidak ditemukan', 'voucher_not_found', 404);
    }

    public static function voucherUsed(): self
    {
        return new self('Voucher sudah dipakai', 'voucher_used', 409);
    }

    public static function voucherExpired(): self
    {
        return new self('Voucher sudah kedaluwarsa', 'voucher_expired', 422);
    }

    public static function wrongOutlet(): self
    {
        return new self('Voucher ini bukan untuk outlet ini', 'wrong_outlet', 422);
    }
}

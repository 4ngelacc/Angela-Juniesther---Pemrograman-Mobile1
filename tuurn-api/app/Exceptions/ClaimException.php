<?php

namespace App\Exceptions;

use Exception;

/** Error bisnis saat klaim (kode tidak terdaftar, masih cooldown). */
class ClaimException extends Exception
{
    public function __construct(
        string $message,
        public readonly string $errorCode,
        public readonly int $status,
        public readonly array $extra = [],
    ) {
        parent::__construct($message);
    }

    public static function invalidCode(): self
    {
        return new self('Kode tidak terdaftar', 'invalid_code', 422);
    }

    public static function cooldown(int $secondsLeft): self
    {
        return new self(
            'Kamu masih dalam masa cooldown di merchant ini',
            'cooldown',
            429,
            [
                'cooldown_seconds_left' => $secondsLeft,
                'available_at' => now()->addSeconds($secondsLeft)->toIso8601String(),
            ],
        );
    }
}

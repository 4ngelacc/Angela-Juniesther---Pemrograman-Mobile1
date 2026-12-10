<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

/**
 * Memindahkan 24 reward yang sekarang hardcode di reward_service.dart (Flutter).
 * Aman dijalankan ulang (berdasarkan id).
 */
class RewardSeeder extends Seeder
{
    // Sama dengan _kOfferUntil dan _kVoucherUntil di Flutter.
    // Setelah OFFER_UNTIL lewat, reward tidak bisa ditukar lagi: ubah tanggalnya
    // di sini lalu jalankan seeder ulang.
    private const OFFER_UNTIL = '2026-12-15';
    private const VOUCHER_UNTIL = '2026-12-31';

    private const TAIL = 'Tunjukkan kode voucher ke kasir sebelum membayar.';

    public function run(): void
    {
        $b1g1 = 'Beli 1 minuman apa saja dan dapatkan 1 minuman gratis. ' . self::TAIL;

        $rewards = [
            $this->discount(1, 'Fore', 15, 300),
            $this->nominal(2, "Roti'O", 25, 400),
            $this->free(3, 'Tea Break', 'B1G1', 'B1G1', 'Beli 1 Gratis 1 Semua Minuman', $b1g1, 650),
            $this->discount(4, 'Kopi Kenangan', 15, 270),
            $this->discount(5, 'Kopi Kenangan', 20, 500),
            $this->discount(6, 'Janji Jiwa', 10, 200),
            $this->discount(7, 'Fore', 25, 550),
            $this->nominal(8, 'Kopi Kenangan', 10, 180),
            $this->nominal(9, 'Janji Jiwa', 15, 250),
            $this->nominal(10, 'Fore', 50, 800),
            $this->nominal(11, 'Tea Break', 20, 320),
            $this->nominal(12, 'Kopi Kenangan', 25, 420),
            $this->free(13, 'Kopi Kenangan', 'B1G1', 'B1G1', 'Beli 1 Gratis 1 Semua Minuman', $b1g1, 600),
            $this->free(14, 'Fore', 'B1G1', 'B1G1', 'Beli 1 Gratis 1 Semua Minuman', $b1g1, 700),
            $this->free(15, 'Janji Jiwa', 'Gratis 1 Minuman', 'Gratis', 'Gratis 1 Minuman Reguler',
                'Dapatkan 1 minuman reguler gratis pilihan kamu. ' . self::TAIL, 450),
            $this->free(16, 'Tea Break', 'Gratis Topping', 'Gratis', 'Gratis Topping Pilihan',
                'Dapatkan 1 topping gratis untuk setiap minuman kamu. ' . self::TAIL, 120),
            $this->free(17, "Roti'O", 'Gratis Roti', 'Gratis', "Gratis 1 Roti'O Original",
                "Dapatkan 1 Roti'O Original gratis. " . self::TAIL, 350),
            $this->discount(18, 'Janji Jiwa', 30, 900),
            $this->discount(19, "Roti'O", 10, 150, 'semua produk'),
            $this->discount(20, 'Tea Break', 20, 380),
            $this->nominal(21, 'Kopi Kenangan', 100, 1500),
            $this->free(22, 'Janji Jiwa', 'B1G1', 'B1G1', 'Beli 1 Gratis 1 Semua Minuman', $b1g1, 620),
            $this->free(23, 'Fore', 'Gratis Upsize', 'Gratis', 'Gratis Upsize Semua Minuman',
                'Upsize minuman kamu ke ukuran lebih besar tanpa biaya tambahan. ' . self::TAIL, 100),
            $this->free(24, "Roti'O", 'Gratis 1 Roti', 'Gratis', 'Gratis 1 Roti Pilihan',
                'Dapatkan 1 roti pilihan gratis. ' . self::TAIL, 280),
        ];

        foreach ($rewards as $reward) {
            DB::table('rewards')->updateOrInsert(
                ['id' => $reward['id']],
                $reward + [
                    'offer_until' => self::OFFER_UNTIL,
                    'voucher_until' => self::VOUCHER_UNTIL,
                    'is_active' => true,
                    'created_at' => now(),
                    'updated_at' => now(),
                ]
            );
        }
    }

    /** Diskon persen, mis. "Diskon 20% Semua Minuman". */
    private function discount(int $id, string $outlet, int $percent, int $cost, string $scope = 'semua minuman'): array
    {
        return [
            'id' => $id,
            'type' => 'discount',
            'title' => "Diskon {$percent}%",
            'outlet' => $outlet,
            'cost' => $cost,
            'ticket_label' => 'Diskon',
            'ticket_value' => "{$percent}%",
            'ticket_title' => "Diskon {$percent}% {$scope}",
            'detail_title' => "Diskon {$percent}% " . ucwords($scope),
            'description' => "Nikmati diskon {$percent}% untuk {$scope} reguler. " . self::TAIL,
        ];
    }

    /** Voucher nominal rupiah, mis. "Voucher 25rb". */
    private function nominal(int $id, string $outlet, int $thousand, int $cost): array
    {
        return [
            'id' => $id,
            'type' => 'voucher',
            'title' => "Voucher {$thousand}rb",
            'outlet' => $outlet,
            'cost' => $cost,
            'ticket_label' => 'Voucher',
            'ticket_value' => "Rp{$thousand}rb",
            'ticket_title' => "Voucher Rp {$thousand}.000",
            'detail_title' => "Voucher Belanja Rp{$thousand}.000",
            'description' => "Gunakan voucher senilai Rp{$thousand}.000 untuk pembelian di outlet {$outlet}. " . self::TAIL,
        ];
    }

    /** Reward gratis (B1G1, gratis minuman, topping, dst). */
    private function free(int $id, string $outlet, string $title, string $ticketValue, string $detailTitle, string $description, int $cost): array
    {
        return [
            'id' => $id,
            'type' => 'free',
            'title' => $title,
            'outlet' => $outlet,
            'cost' => $cost,
            'ticket_label' => 'Gratis',
            'ticket_value' => $ticketValue,
            'ticket_title' => $detailTitle,
            'detail_title' => $detailTitle,
            'description' => $description,
        ];
    }
}

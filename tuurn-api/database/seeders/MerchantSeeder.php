<?php

namespace Database\Seeders;

use App\Models\Merchant;
use Illuminate\Database\Seeder;

class MerchantSeeder extends Seeder
{
    public function run(): void
    {
        // Sama dengan kDefaultHours & kDefaultTerms di Flutter
        $defaultHours = [
            ['label' => 'Senin - Jumat', 'days' => [1, 2, 3, 4, 5], 'open_hour' => 7, 'close_hour' => 22],
            ['label' => 'Sabtu', 'days' => [6], 'open_hour' => 8, 'close_hour' => 23],
            ['label' => 'Minggu', 'days' => [7], 'open_hour' => 8, 'close_hour' => 21],
        ];

        $defaultTerms = [
            'Wajib membawa wadah sendiri saat memesan',
            'Scan QR di meja kasir setelah transaksi',
            '1 klaim per pengguna setiap 4 jam',
            'Tidak berlaku untuk menu paket promo',
        ];

        // Kolom yang tidak diisi memakai default dari migration
        // (Kafe, 25 poin, 0,4 km, promo "Diskon 15%").
        $merchants = [
            ['code' => 'KS-2047-AB', 'name' => 'Kopi Kenangan'],
            [
                'code' => 'RO-3318-GH',
                'name' => "Roti'O",
                'category' => 'Toko Roti',
                'points' => 10,
                'distance_km' => 0.9,
                'address' => 'Jl. Gajah Mada No. 5, Sidoarjo',
                'promo_title' => 'Diskon 10%',
                'promo_desc' => 'Berlaku tiap bawa kotak makan / wadah sendiri',
            ],
            [
                'code' => 'FR-1031-CD',
                'name' => 'Fore',
                'distance_km' => 1.2,
                'address' => 'Jl. Pahlawan No. 21, Sidoarjo',
            ],
            [
                'code' => 'JJ-5520-EF',
                'name' => 'Janji Jiwa',
                'distance_km' => 1.8,
                'address' => 'Jl. Diponegoro No. 8, Sidoarjo',
            ],
        ];

        foreach ($merchants as $data) {
            $data += ['address' => 'Jl. Raya Sidoarjo No. 12, Sidoarjo'];

            $merchant = Merchant::updateOrCreate(['code' => $data['code']], $data);

            // Seeder aman dijalankan ulang: jam & syarat dibuat ulang
            $merchant->hours()->delete();
            $merchant->terms()->delete();

            foreach ($defaultHours as $i => $h) {
                $merchant->hours()->create($h + ['sort' => $i]);
            }
            foreach ($defaultTerms as $i => $body) {
                $merchant->terms()->create(['body' => $body, 'sort' => $i]);
            }
        }
    }
}

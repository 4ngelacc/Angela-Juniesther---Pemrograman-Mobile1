<?php

namespace App\Services;

use App\Models\Claim;
use App\Models\User;
use Illuminate\Support\Carbon;

class ImpactService
{
    /** Ringkasan dampak satu bulan (sama dengan impactOf di claim_service.dart). */
    public function monthly(User $user, int $year, int $month): array
    {
        $start = Carbon::create($year, $month, 1, 0, 0, 0)->startOfMonth();
        $end = $start->copy()->endOfMonth();

        $claims = Claim::query()
            ->select('id', 'merchant_id', 'plastic_count', 'co2_kg', 'created_at')
            ->with('merchant:id,name')
            ->where('user_id', $user->id)
            ->whereBetween('created_at', [$start, $end])
            ->get();

        // Bulan yang lebih dari 28 hari dibagi 5 minggu, selain itu 4 minggu
        $weekCount = $start->daysInMonth > 28 ? 5 : 4;
        $weekly = array_fill(0, $weekCount, 0);
        $perOutlet = [];
        $plastic = 0;
        $co2 = 0.0;

        foreach ($claims as $claim) {
            $plastic += $claim->plastic_count;
            $co2 += $claim->co2_kg;

            // tanggal 1-7 = minggu 1, 8-14 = minggu 2, dst
            $week = min(max(intdiv($claim->created_at->day - 1, 7), 0), $weekCount - 1);
            $weekly[$week] += $claim->plastic_count;

            $name = (string) $claim->merchant->name;
            $perOutlet[$name] = ($perOutlet[$name] ?? 0) + $claim->plastic_count;
        }

        return [
            'year' => $year,
            'month' => $month,
            'plastic' => $plastic,
            'co2_kg' => round($co2, 2),
            'weekly' => $weekly,
            'outlets' => $this->shares($perOutlet, $plastic),
        ];
    }

    /**
     * Porsi per outlet untuk diagram lingkaran: 2 outlet terbanyak + "Lainnya".
     * Persen item terakhir = 100 - jumlah persen sebelumnya, jadi total selalu 100.
     */
    private function shares(array $perOutlet, int $total): array
    {
        if ($total === 0) {
            return [];
        }

        $entries = [];
        foreach ($perOutlet as $name => $count) {
            $entries[] = ['name' => (string) $name, 'count' => $count];
        }

        // terbanyak dulu; kalau sama, urut nama
        usort($entries, fn ($a, $b) => ($b['count'] <=> $a['count']) ?: strcmp($a['name'], $b['name']));

        $top = array_slice($entries, 0, 2);
        $rest = array_sum(array_column(array_slice($entries, 2), 'count'));

        if ($rest > 0) {
            $top[] = ['name' => 'Lainnya', 'count' => $rest];
        }

        $result = [];
        $used = 0;
        $last = count($top) - 1;

        foreach ($top as $i => $entry) {
            $percent = $i === $last
                ? 100 - $used
                : (int) round($entry['count'] * 100 / $total);

            $used += $percent;

            $result[] = [
                'name' => $entry['name'],
                'count' => $entry['count'],
                'percent' => $percent,
            ];
        }

        return $result;
    }
}

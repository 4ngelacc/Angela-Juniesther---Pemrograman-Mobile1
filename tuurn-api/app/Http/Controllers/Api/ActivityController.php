<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ActivityResource;
use App\Models\Claim;
use App\Models\PointTransaction;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ActivityController extends Controller
{
    /**
     * GET /api/activities?limit=50&type=claim|voucher
     * Gabungan klaim dan penukaran voucher, terbaru di atas.
     * Home: pakai ?limit=3.
     */
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $limit = min(max((int) $request->query('limit', 50), 1), 100);
        $type = $request->query('type');

        $items = collect();

        if (! $type || $type === 'claim') {
            Claim::with('merchant:id,name')
                ->where('user_id', $userId)
                ->latest()->latest('id')
                ->limit($limit)
                ->get()
                ->each(fn (Claim $c) => $items->push([
                    'type' => 'claim',
                    'title' => 'Klaim di ' . $c->merchant->name,
                    'outlet' => $c->merchant->name,
                    'points' => $c->points,
                    'plastic_count' => $c->plastic_count,
                    'co2_kg' => $c->co2_kg,
                    'time' => $c->created_at,
                ]));
        }

        if (! $type || $type === 'voucher') {
            // Penukaran voucher dicatat di ledger poin dengan type "voucher"
            PointTransaction::where('user_id', $userId)
                ->where('type', 'voucher')
                ->latest()->latest('id')
                ->limit($limit)
                ->get()
                ->each(fn (PointTransaction $t) => $items->push([
                    'type' => 'voucher',
                    'title' => $t->description,
                    'outlet' => null,
                    'points' => $t->points,          // negatif
                    'plastic_count' => 0,
                    'co2_kg' => 0,
                    'time' => $t->created_at,
                ]));
        }

        $sorted = $items->sortByDesc(fn ($i) => $i['time']->getTimestamp())->take($limit)->values();

        return ApiResponse::success([
            // false = pengguna baru (belum pernah klaim berhasil)
            'has_claims' => Claim::where('user_id', $userId)->exists(),
            'items' => ActivityResource::collection($sorted),
        ]);
    }
}

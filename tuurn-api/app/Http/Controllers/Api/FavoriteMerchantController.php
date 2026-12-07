<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\MerchantResource;
use App\Models\FavoriteMerchant;
use App\Models\Merchant;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FavoriteMerchantController extends Controller
{
    /** GET /api/merchants/favorites : merchant favorit user, yang terbaru di atas */
    public function index(Request $request): JsonResponse
    {
        $merchants = Merchant::query()
            ->join('favorite_merchants', 'favorite_merchants.merchant_id', '=', 'merchants.id')
            ->where('favorite_merchants.user_id', $request->user()->id)
            ->where('merchants.is_active', true)
            ->orderByDesc('favorite_merchants.created_at')
            ->select('merchants.*')
            ->with(['hours', 'terms'])
            ->get()
            ->each(fn (Merchant $m) => $m->setAttribute('is_favorite', true));

        return ApiResponse::success(MerchantResource::collection($merchants));
    }

    /** POST /api/merchants/{id}/favorite : tambah atau hapus dari favorit */
    public function toggle(Request $request, int $id): JsonResponse
    {
        $merchant = Merchant::where('is_active', true)->find($id);

        if (! $merchant) {
            return ApiResponse::error('Merchant tidak ditemukan', 404);
        }

        $favorite = FavoriteMerchant::where('user_id', $request->user()->id)
            ->where('merchant_id', $merchant->id)
            ->first();

        if ($favorite) {
            $favorite->delete();
            $isFavorite = false;
        } else {
            FavoriteMerchant::create([
                'user_id' => $request->user()->id,
                'merchant_id' => $merchant->id,
            ]);
            $isFavorite = true;
        }

        return ApiResponse::success(
            ['is_favorite' => $isFavorite],
            $isFavorite ? 'Ditambahkan ke favorit' : 'Dihapus dari favorit'
        );
    }
}

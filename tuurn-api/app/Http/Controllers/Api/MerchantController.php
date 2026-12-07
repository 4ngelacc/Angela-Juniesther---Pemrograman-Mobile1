<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\MerchantResource;
use App\Models\Merchant;
use App\Services\ClaimService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MerchantController extends Controller
{
    public function __construct(private ClaimService $claims)
    {
    }

    /** GET /api/merchants?search=kopi */
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;

        $query = Merchant::query()
            ->where('is_active', true)
            ->with(['hours', 'terms'])
            ->withExists(['favorites as is_favorite' => fn ($q) => $q->where('user_id', $userId)])
            ->orderBy('id'); // urutan = urutan di halaman Merchant

        // Cari berdasarkan nama atau kategori (seperti di halaman Merchant Flutter)
        if ($search = trim((string) $request->query('search'))) {
            $like = '%' . strtolower($search) . '%';
            $query->where(function ($q) use ($like) {
                $q->whereRaw('LOWER(name) LIKE ?', [$like])
                  ->orWhereRaw('LOWER(category) LIKE ?', [$like]);
            });
        }

        return ApiResponse::success(MerchantResource::collection($query->get()));
    }

    /** GET /api/merchants/{id} */
    public function show(Request $request, int $id): JsonResponse
    {
        $user = $request->user();

        $merchant = Merchant::query()
            ->where('is_active', true)
            ->with(['hours', 'terms'])
            ->withExists(['favorites as is_favorite' => fn ($q) => $q->where('user_id', $user->id)])
            ->find($id);

        if (! $merchant) {
            return ApiResponse::error('Merchant tidak ditemukan', 404);
        }

        $data = (new MerchantResource($merchant))->resolve();
        $data['claim_status'] = $this->claims->statusFor($user, $merchant);

        return ApiResponse::success($data);
    }
}

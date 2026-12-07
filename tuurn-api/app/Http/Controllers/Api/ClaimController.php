<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\ClaimException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Claim\StoreClaimRequest;
use App\Http\Resources\ClaimResource;
use App\Services\ClaimService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class ClaimController extends Controller
{
    public function __construct(private ClaimService $claims)
    {
    }

    /** POST /api/claims  body: { "code": "KS-2047-AB" } (scan QR dan kode manual sama saja) */
    public function store(StoreClaimRequest $request): JsonResponse
    {
        try {
            $result = $this->claims->claim($request->user(), $request->code);
        } catch (ClaimException $e) {
            return ApiResponse::error(
                $e->getMessage(),
                $e->status,
                ['code' => $e->errorCode] + $e->extra
            );
        }

        $data = (new ClaimResource($result['claim']))->resolve();
        $data['total_points'] = $result['total_points'];

        return ApiResponse::success($data, 'Klaim berhasil', 201);
    }
}

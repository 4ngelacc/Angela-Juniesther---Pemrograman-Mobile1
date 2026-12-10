<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\RewardException;
use App\Http\Controllers\Controller;
use App\Http\Resources\RewardResource;
use App\Http\Resources\UserVoucherResource;
use App\Models\Reward;
use App\Models\UserVoucher;
use App\Services\RewardService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class RewardController extends Controller
{
    public function __construct(private RewardService $rewards)
    {
    }

    /** GET /api/rewards?type=discount|free|voucher : Katalog Reward */
    public function index(Request $request): JsonResponse
    {
        $validator = Validator::make($request->query(), [
            'type' => ['nullable', 'in:discount,free,voucher'],
        ], ['type.in' => 'Type harus discount, free, atau voucher']);

        if ($validator->fails()) {
            return ApiResponse::error('Data tidak valid', 422, $validator->errors());
        }

        $points = $request->user()->points;

        $items = $this->rewards->catalog($request->query('type') ?: null)
            ->each(fn (Reward $r) => $r->setAttribute('affordable', $r->cost <= $points));

        return ApiResponse::success([
            'points' => $points,
            'affordable_count' => $this->rewards->affordableCount($points),
            'items' => RewardResource::collection($items),
        ]);
    }

    /** GET /api/rewards/overview?count=3 : data halaman Reward dan rekomendasi Home */
    public function overview(Request $request): JsonResponse
    {
        $user = $request->user();
        $points = $user->points;
        $count = min(max((int) $request->query('count', 3), 1), 10);

        $recommended = $this->rewards->recommended($points, $count)
            ->each(fn (Reward $r) => $r->setAttribute('affordable', $r->cost <= $points));

        return ApiResponse::success([
            'points' => $points,
            'affordable_count' => $this->rewards->affordableCount($points),
            'active_vouchers_count' => UserVoucher::where('user_id', $user->id)->active()->count(),
            'recommended' => RewardResource::collection($recommended),
        ]);
    }

    /** GET /api/rewards/{id} : Detail Reward */
    public function show(Request $request, int $id): JsonResponse
    {
        $reward = Reward::available()->find($id);

        if (! $reward) {
            throw RewardException::notFound();
        }

        $points = $request->user()->points;
        $reward->setAttribute('affordable', $reward->cost <= $points);

        return ApiResponse::success([
            'points' => $points,
            'reward' => new RewardResource($reward),
        ]);
    }

    /** POST /api/rewards/{id}/purchase : tombol "Ya, Tukar" */
    public function purchase(Request $request, int $id): JsonResponse
    {
        $user = $request->user();

        $voucher = $this->rewards->purchase($user, $id);

        return ApiResponse::success([
            'voucher' => new UserVoucherResource($voucher),
            'remaining_points' => $user->points,   // untuk halaman Penukaran Voucher
        ], 'Penukaran berhasil', 201);
    }
}

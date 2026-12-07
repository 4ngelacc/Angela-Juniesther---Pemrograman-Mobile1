<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\RewardException;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserVoucherResource;
use App\Models\UserVoucher;
use App\Services\RewardService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class VoucherController extends Controller
{
    public function __construct(private RewardService $rewards)
    {
    }

    /** GET /api/vouchers?status=active|used|expired (default: active) : Voucher Saya */
    public function index(Request $request): JsonResponse
    {
        $validator = Validator::make($request->query(), [
            'status' => ['nullable', 'in:active,used,expired'],
        ], ['status.in' => 'Status harus active, used, atau expired']);

        if ($validator->fails()) {
            return ApiResponse::error('Data tidak valid', 422, $validator->errors());
        }

        $userId = $request->user()->id;
        $status = $request->query('status') ?: 'active';

        $query = UserVoucher::with('reward')->where('user_id', $userId);

        match ($status) {
            'used' => $query->used()->orderByDesc('used_at')->orderByDesc('id'),
            'expired' => $query->expired()->orderByDesc('id'),
            default => $query->active()->orderByDesc('id'),   // yang terbaru di atas
        };

        $count = fn (string $scope) => UserVoucher::where('user_id', $userId)->{$scope}()->count();

        return ApiResponse::success([
            'active_count' => $count('active'),   // "3 aktif"
            'used_count' => $count('used'),
            'expired_count' => $count('expired'),
            'items' => UserVoucherResource::collection($query->get()),
        ]);
    }

    /** GET /api/vouchers/{id} : Detail Voucher (juga untuk cek apakah sudah dipakai kasir) */
    public function show(Request $request, int $id): JsonResponse
    {
        return ApiResponse::success(
            new UserVoucherResource($this->findOwned($request, $id))
        );
    }

    /**
     * POST /api/vouchers/{id}/use : user menandai voucher sendiri sebagai dipakai.
     * HANYA untuk development / demo (tombol manual di Flutter sekarang).
     * Matikan di production: VOUCHER_SELF_REDEEM=false.
     */
    public function use(Request $request, int $id): JsonResponse
    {
        if (! config('tuurn.allow_self_redeem')) {
            return ApiResponse::error('Voucher hanya bisa dipakai lewat kasir', 403);
        }

        $voucher = $this->rewards->useVoucher($this->findOwned($request, $id));

        return ApiResponse::success(new UserVoucherResource($voucher), 'Voucher berhasil dipakai');
    }

    /**
     * POST /api/vouchers/redeem : dipanggil dari sisi KASIR / merchant (bukan dari app user).
     * Header: X-Redeem-Key: <REDEEM_API_KEY>
     * Body  : { "code": "GP-AB12-CD34", "outlet": "Fore" }   (outlet opsional, untuk mencocokkan)
     */
    public function redeem(Request $request): JsonResponse
    {
        $key = (string) config('tuurn.redeem_key');

        if ($key === '') {
            return ApiResponse::error('Fitur kasir belum diaktifkan', 503);
        }
        if (! hash_equals($key, (string) $request->header('X-Redeem-Key'))) {
            return ApiResponse::error('Tidak diizinkan', 401);
        }

        $validator = Validator::make($request->all(), [
            'code' => ['required', 'string', 'max:50'],
            'outlet' => ['nullable', 'string', 'max:100'],
        ], ['code.required' => 'Kode voucher wajib diisi']);

        if ($validator->fails()) {
            return ApiResponse::error('Data tidak valid', 422, $validator->errors());
        }

        $voucher = UserVoucher::with('reward')
            ->where('code', strtoupper(trim($request->code)))
            ->first();

        if (! $voucher) {
            throw RewardException::voucherNotFound();
        }

        $voucher = $this->rewards->useVoucher($voucher, $request->input('outlet'));

        return ApiResponse::success([
            'code' => $voucher->code,
            'title' => $voucher->reward->ticket_title,
            'outlet' => $voucher->reward->outlet,
            'used_at' => $voucher->used_at->toIso8601String(),
        ], 'Voucher berhasil dipakai');
    }

    private function findOwned(Request $request, int $id): UserVoucher
    {
        $voucher = UserVoucher::with('reward')
            ->where('user_id', $request->user()->id)
            ->find($id);

        if (! $voucher) {
            throw RewardException::voucherNotFound();
        }

        return $voucher;
    }
}

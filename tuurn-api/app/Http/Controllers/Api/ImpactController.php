<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\ImpactService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class ImpactController extends Controller
{
    public function __construct(private ImpactService $impact)
    {
    }

    /** GET /api/impact?year=2026&month=12  (tanpa parameter = bulan ini) */
    public function show(Request $request): JsonResponse
    {
        $validator = Validator::make($request->query(), [
            'year' => ['nullable', 'integer', 'between:2000,2100'],
            'month' => ['nullable', 'integer', 'between:1,12'],
        ], [
            'year.integer' => 'Tahun tidak valid',
            'year.between' => 'Tahun tidak valid',
            'month.integer' => 'Bulan tidak valid',
            'month.between' => 'Bulan harus 1 sampai 12',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Data tidak valid', 422, $validator->errors());
        }

        $year = (int) ($request->query('year') ?: now()->year);
        $month = (int) ($request->query('month') ?: now()->month);

        return ApiResponse::success(
            $this->impact->monthly($request->user(), $year, $month)
        );
    }
}

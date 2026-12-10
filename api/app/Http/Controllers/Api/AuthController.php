<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\PointService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function __construct(private PointService $points)
    {
    }

    /** POST /api/auth/register */
    public function register(RegisterRequest $request): JsonResponse
    {
        $user = DB::transaction(function () use ($request) {
            $user = User::create([
                'name' => $request->name,
                'email' => $request->email,
                'phone' => $request->phone,
                'password' => $request->password, // di-hash otomatis oleh cast 'hashed'
            ]);

            // Bonus 25 poin untuk user baru
            $this->points->giveWelcomeBonus($user);

            return $user;
        });

        $token = $user->createToken('tuurn-mobile')->plainTextToken;

        return ApiResponse::success([
            'user' => new UserResource($user),
            'token' => $token,
        ], 'Pendaftaran berhasil', 201);
    }

    /** POST /api/auth/login */
    public function login(LoginRequest $request): JsonResponse
    {
        $identifier = strtolower(trim($request->identifier));

        // Cari berdasarkan email, atau nama lengkap (tidak peka huruf besar-kecil).
        // Nama tidak unik, jadi cek password ke semua kandidat.
        $candidates = User::query()
            ->whereRaw('LOWER(email) = ?', [$identifier])
            ->orWhereRaw('LOWER(name) = ?', [$identifier])
            ->get();

        $user = $candidates->first(
            fn (User $u) => Hash::check($request->password, $u->password)
        );

        if (! $user) {
            return ApiResponse::error('Email/username atau password salah', 401);
        }

        $token = $user->createToken('tuurn-mobile')->plainTextToken;

        return ApiResponse::success([
            'user' => new UserResource($user),
            'token' => $token,
        ], 'Login berhasil');
    }

    /** POST /api/auth/logout (butuh token) */
    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return ApiResponse::success(null, 'Logout berhasil');
    }
}

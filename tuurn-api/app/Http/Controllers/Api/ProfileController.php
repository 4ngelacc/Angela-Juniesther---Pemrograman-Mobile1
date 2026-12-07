<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Profile\UpdateProfileRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;

class ProfileController extends Controller
{
    /** GET /api/profile */
    public function show(Request $request): JsonResponse
    {
        return ApiResponse::success([
            'user' => $this->profileData($request->user()),
        ]);
    }

    /**
     * POST /api/profile  (multipart/form-data)
     * Pakai POST, bukan PUT, karena PHP tidak membaca file upload di PUT.
     */
    public function update(UpdateProfileRequest $request): JsonResponse
    {
        $user = $request->user();

        $user->name = $request->name;
        $user->email = $request->email;

        if ($request->hasFile('photo')) {
            // Foto dari galeri (avatar_id tetap disimpan kalau ikut dikirim)
            $this->deletePhoto($user);
            $user->photo_path = $request->file('photo')->store('avatars', 'public');

            if ($request->filled('avatar_id')) {
                $user->avatar_id = $request->avatar_id;
            }
        } elseif ($request->filled('avatar_id')) {
            // Avatar bawaan menggantikan foto galeri (sama seperti di Flutter)
            $this->deletePhoto($user);
            $user->photo_path = null;
            $user->avatar_id = $request->avatar_id;
        }

        $user->save();

        return ApiResponse::success([
            'user' => $this->profileData($user),
        ], 'Profil berhasil diperbarui');
    }

    private function deletePhoto(User $user): void
    {
        if ($user->photo_path) {
            Storage::disk('public')->delete($user->photo_path);
        }
    }

    /** Data user + statistik untuk halaman Profil dan sapaan di Home. */
    private function profileData(User $user): array
    {
        $data = (new UserResource($user))->resolve();

        // Statistik voucher. Tabel user_vouchers baru dibuat nanti (fitur Reward),
        // jadi sementara dijaga supaya endpoint ini tidak error.
        // TODO: hapus Schema::hasTable setelah tabel user_vouchers ada.
        $claims = 0;   // Klaim   = voucher yang sudah dipakai
        $active = 0;   // Voucher = sudah ditukar poin tapi belum dipakai

        if (Schema::hasTable('user_vouchers')) {
            $vouchers = DB::table('user_vouchers')->where('user_id', $user->id);
            $claims = (clone $vouchers)->whereNotNull('used_at')->count();
            $active = (clone $vouchers)->whereNull('used_at')->count();
        }

        $data['claims_count'] = $claims;
        $data['active_vouchers_count'] = $active;

        return $data;
    }
}

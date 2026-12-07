<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Profile\UpdateProfileRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Models\UserVoucher;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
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

        // Klaim   = voucher yang sudah dipakai
        // Voucher = sudah ditukar poin tapi belum dipakai (dan belum kedaluwarsa)
        $data['claims_count'] = UserVoucher::where('user_id', $user->id)->used()->count();
        $data['active_vouchers_count'] = UserVoucher::where('user_id', $user->id)->active()->count();

        return $data;
    }
}

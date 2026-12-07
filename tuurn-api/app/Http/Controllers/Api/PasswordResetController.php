<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\ForgotPasswordRequest;
use App\Http\Requests\Auth\ResetPasswordRequest;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;

class PasswordResetController extends Controller
{
    /** Masa berlaku kode (menit). */
    private const EXPIRE_MINUTES = 15;

    /** POST /api/auth/forgot-password : kirim kode 6 digit ke email */
    public function forgot(ForgotPasswordRequest $request): JsonResponse
    {
        $user = User::whereRaw('LOWER(email) = ?', [$request->email])->first();

        if ($user) {
            $code = (string) random_int(100000, 999999);

            // Pakai tabel bawaan Laravel: password_reset_tokens
            DB::table('password_reset_tokens')->updateOrInsert(
                ['email' => $user->email],
                ['token' => Hash::make($code), 'created_at' => now()]
            );

            try {
                Mail::raw(
                    "Kode reset password Tuurn kamu: {$code}\n\n"
                    . 'Berlaku ' . self::EXPIRE_MINUTES . " menit. Abaikan email ini jika bukan kamu yang meminta.",
                    fn ($m) => $m->to($user->email)->subject('Kode Reset Password Tuurn')
                );
            } catch (\Throwable $e) {
                report($e); // gagal kirim email dicatat di log, respons tetap sama
            }
        }

        // Respons selalu sama supaya orang lain tidak bisa menebak email yang terdaftar.
        return ApiResponse::success(null, 'Jika email terdaftar, kode reset sudah dikirim');
    }

    /** POST /api/auth/reset-password : ganti password pakai kode */
    public function reset(ResetPasswordRequest $request): JsonResponse
    {
        $invalid = ApiResponse::error('Kode tidak valid atau sudah kedaluwarsa', 422);

        $user = User::whereRaw('LOWER(email) = ?', [$request->email])->first();
        if (! $user) {
            return $invalid;
        }

        $row = DB::table('password_reset_tokens')->where('email', $user->email)->first();

        if (
            ! $row
            || ! Hash::check($request->code, $row->token)
            || Carbon::parse($row->created_at)->addMinutes(self::EXPIRE_MINUTES)->isPast()
        ) {
            return $invalid;
        }

        $user->password = $request->password; // di-hash otomatis oleh cast 'hashed'
        $user->save();

        DB::table('password_reset_tokens')->where('email', $user->email)->delete();
        $user->tokens()->delete(); // semua perangkat harus login ulang

        return ApiResponse::success(null, 'Password berhasil diganti, silakan login');
    }
}

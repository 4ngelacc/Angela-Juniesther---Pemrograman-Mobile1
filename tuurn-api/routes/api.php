<?php

use App\Http\Controllers\Api\ActivityController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ClaimController;
use App\Http\Controllers\Api\FavoriteMerchantController;
use App\Http\Controllers\Api\ImpactController;
use App\Http\Controllers\Api\MerchantController;
use App\Http\Controllers\Api\PasswordResetController;
use App\Http\Controllers\Api\ProfileController;
use Illuminate\Support\Facades\Route;

Route::prefix('auth')->group(function () {
    Route::post('register', [AuthController::class, 'register']);
    Route::post('login', [AuthController::class, 'login']);

    // Lupa password (dibatasi 5 permintaan per menit)
    Route::post('forgot-password', [PasswordResetController::class, 'forgot'])->middleware('throttle:5,1');
    Route::post('reset-password', [PasswordResetController::class, 'reset'])->middleware('throttle:5,1');

    Route::middleware('auth:sanctum')->group(function () {
        Route::post('logout', [AuthController::class, 'logout']);
    });
});

Route::middleware('auth:sanctum')->group(function () {
    // Profil
    Route::get('profile', [ProfileController::class, 'show']);
    Route::post('profile', [ProfileController::class, 'update']);

    // Merchant (route "favorites" harus di atas "{id}")
    Route::get('merchants', [MerchantController::class, 'index']);
    Route::get('merchants/favorites', [FavoriteMerchantController::class, 'index']);
    Route::get('merchants/{id}', [MerchantController::class, 'show'])->whereNumber('id');
    Route::post('merchants/{id}/favorite', [FavoriteMerchantController::class, 'toggle'])->whereNumber('id');

    // Klaim (dibatasi 10 percobaan per menit supaya kode QR tidak bisa ditebak-tebak)
    Route::post('claims', [ClaimController::class, 'store'])->middleware('throttle:10,1');

    // Riwayat aktivitas
    Route::get('activities', [ActivityController::class, 'index']);

    // Dampak (halaman Impact)
    Route::get('impact', [ImpactController::class, 'show']);
});

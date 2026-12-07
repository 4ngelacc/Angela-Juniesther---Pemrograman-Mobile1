<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('claims', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('merchant_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('points');                    // poin yang didapat saat klaim
            $table->unsignedInteger('plastic_count')->default(1); // kemasan plastik yang dicegah
            $table->decimal('co2_kg', 8, 2)->default(0);          // estimasi CO2 yang berkurang
            $table->timestamps();                                 // created_at = waktu klaim

            // dipakai untuk cek cooldown & riwayat
            $table->index(['user_id', 'merchant_id', 'created_at']);
            $table->index(['user_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('claims');
    }
};

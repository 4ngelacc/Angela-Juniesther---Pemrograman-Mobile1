<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('user_vouchers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('reward_id')->constrained()->restrictOnDelete();
            $table->string('code', 20)->unique();          // GP-XXXX-XXXX
            $table->unsignedInteger('cost');               // poin yang dibayar saat tukar
            $table->date('valid_until');                   // salinan voucher_until saat dibeli
            $table->timestamp('used_at')->nullable();      // kosong = belum dipakai
            $table->timestamps();                          // created_at = waktu tukar

            $table->index(['user_id', 'used_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('user_vouchers');
    }
};

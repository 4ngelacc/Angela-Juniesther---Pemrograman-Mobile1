<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('merchants', function (Blueprint $table) {
            $table->id();
            // Isi QR di kasir. Hanya kode yang terdaftar di sini yang bisa diklaim.
            $table->string('code', 30)->unique();
            $table->string('name');
            $table->string('category', 50)->default('Kafe');
            $table->unsignedInteger('points')->default(25);        // poin per klaim
            $table->decimal('distance_km', 4, 1)->default(0.4);
            $table->string('address');
            $table->string('promo_label')->default('PROMO WADAH SENDIRI');
            $table->string('promo_title')->default('Diskon 15%');
            $table->string('promo_desc')->default('Berlaku tiap bawa tumbler / wadah sendiri');
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('merchants');
    }
};

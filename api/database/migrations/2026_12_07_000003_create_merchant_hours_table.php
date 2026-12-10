<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('merchant_hours', function (Blueprint $table) {
            $table->id();
            $table->foreignId('merchant_id')->constrained()->cascadeOnDelete();
            $table->string('label', 50);                  // "Senin - Jumat"
            $table->json('days');                         // hari ISO: 1 = Senin ... 7 = Minggu
            $table->unsignedTinyInteger('open_hour');     // 0-24
            $table->unsignedTinyInteger('close_hour');    // 0-24
            $table->unsignedSmallInteger('sort')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('merchant_hours');
    }
};

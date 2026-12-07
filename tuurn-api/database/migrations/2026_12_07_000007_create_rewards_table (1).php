<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('rewards', function (Blueprint $table) {
            $table->id();
            $table->string('type', 20)->index();      // discount | free | voucher
            $table->string('title');                  // "Diskon 15%"
            $table->string('outlet');                 // nama outlet, mis. "Fore"
            $table->unsignedInteger('cost');          // harga dalam poin
            $table->string('ticket_label');           // teks kecil di tiket: "Diskon"
            $table->string('ticket_value');           // teks besar di tiket: "15%"
            $table->string('ticket_title');           // judul di Voucher Saya
            $table->string('detail_title');           // judul di Detail Reward
            $table->text('description');
            $table->date('offer_until');              // reward bisa ditukar sampai tanggal ini
            $table->date('voucher_until');            // voucher hasil tukar berlaku sampai tanggal ini
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('rewards');
    }
};

<?php

return [

    /*
    | Kunci rahasia untuk endpoint kasir (POST /api/vouchers/redeem).
    | Isi di .env, jangan dimasukkan ke aplikasi Flutter.
    */
    'redeem_key' => env('REDEEM_API_KEY'),

    /*
    | true  = user boleh menandai voucher dipakai dari app (demo / development).
    | false = voucher hanya bisa dipakai lewat endpoint kasir (production).
    */
    'allow_self_redeem' => (bool) env('VOUCHER_SELF_REDEEM', false),

];

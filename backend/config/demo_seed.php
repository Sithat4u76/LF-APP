<?php

return [
    'admin' => [
        'name' => env('SEED_ADMIN_NAME', 'NUBB Campus Admin'),
        'email' => env('SEED_ADMIN_EMAIL'),
        'password' => env('SEED_ADMIN_PASSWORD'),
    ],
    'users' => [
        'password' => env('SEED_DEMO_PASSWORD'),
        'reporter_email' => env('SEED_REPORTER_EMAIL', 'sokha.chan@nubb.edu.kh'),
        'claimant_email' => env('SEED_CLAIMANT_EMAIL', 'dara.kem@nubb.edu.kh'),
    ],
];

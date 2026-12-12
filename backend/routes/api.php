<?php

use App\Http\Controllers\Api\AccountController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ClaimController;
use App\Http\Controllers\Api\DeviceTokenController;
use App\Http\Controllers\Api\ItemController;
use App\Http\Controllers\Api\LookupController;
use App\Http\Controllers\Api\ModerationController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\TelegramWebhookController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::middleware('throttle:10,1')->group(function () {
        Route::post('register', [AuthController::class, 'register']);
        Route::post('login', [AuthController::class, 'login']);
        Route::post('forgot-password', [AccountController::class, 'forgot']);
    });
    Route::get('items', [ItemController::class, 'index']);
    Route::get('items/{item}', [ItemController::class, 'show']);
    Route::get('lookups', [LookupController::class, 'index']);
    Route::post('telegram/webhook', [TelegramWebhookController::class, 'handle']);
    Route::middleware('auth:sanctum')->group(function () {
        Route::get('me', [AuthController::class, 'me']);
        Route::patch('me', [AuthController::class, 'update']);
        Route::post('logout', [AuthController::class, 'logout']);
        Route::post('me/fcm-token', [DeviceTokenController::class, 'store']);
        Route::delete('me/fcm-token', [DeviceTokenController::class, 'destroy']);
        Route::post('email/verification-notification', [AccountController::class, 'resend'])->middleware('throttle:6,1');
        Route::middleware('verified')->group(function () {
            Route::get('items/{item}/images/{image}', [ItemController::class, 'image']);
            Route::post('items/{item}/flags', [ItemController::class, 'flag']);
            Route::post('items/{item}/claims', [ClaimController::class, 'store']);
            Route::get('reports', [ItemController::class, 'mine']);
            Route::post('reports', [ItemController::class, 'store']);
            Route::get('reports/{item}', [ItemController::class, 'myShow']);
            Route::delete('reports/{item}', [ItemController::class, 'destroy']);
            Route::get('claims', [ClaimController::class, 'index']);
            Route::get('claims/{claim}', [ClaimController::class, 'show']);
            Route::get('claims/{claim}/evidence/{evidence}', [ClaimController::class, 'evidence']);
            Route::get('notifications', [NotificationController::class, 'index']);
            Route::post('notifications/read-all', [NotificationController::class, 'readAll']);
            Route::post('notifications/{notification}/read', [NotificationController::class, 'read']);
            Route::get('me/photo', [AccountController::class, 'photo']);
            Route::post('me/photo', [AccountController::class, 'uploadPhoto']);
            Route::prefix('admin')->group(function () {
                Route::get('reports', [ModerationController::class, 'reports']);
                Route::patch('reports/{item}', [ModerationController::class, 'reviewReport']);
                Route::get('claims', [ModerationController::class, 'claims']);
                Route::patch('claims/{claim}', [ModerationController::class, 'reviewClaim']);
                Route::post('items/{item}/return', [ModerationController::class, 'returnItem']);
                Route::get('flags', [ModerationController::class, 'flags']);
                Route::patch('flags/{flag}', [ModerationController::class, 'reviewFlag']);
            });
        });
    });
});

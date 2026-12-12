<?php

use App\Http\Controllers\AccountWebController;
use App\Http\Controllers\AdminWebController;
use Illuminate\Support\Facades\Route;

Route::get('/', fn () => redirect('/admin'));
Route::get('/email/verify/{id}/{hash}', [AccountWebController::class, 'verify'])->middleware(['signed', 'throttle:6,1'])->name('verification.verify');
Route::get('/reset-password/{token}', [AccountWebController::class, 'resetForm'])->name('password.reset');
Route::post('/reset-password', [AccountWebController::class, 'reset'])->middleware('throttle:6,1')->name('password.update');
Route::get('/admin/login', [AdminWebController::class, 'loginForm'])->name('login');
Route::post('/admin/login', [AdminWebController::class, 'login'])->middleware('throttle:6,1')->name('admin.login');
Route::prefix('admin')->middleware(['auth', 'admin'])->group(function () {
    Route::get('/', [AdminWebController::class, 'dashboard'])->name('admin.dashboard');
    Route::post('logout', [AdminWebController::class, 'logout'])->name('admin.logout');
    Route::post('reports/{item}', [AdminWebController::class, 'reviewReport'])->name('admin.reports.review');
    Route::post('claims/{claim}', [AdminWebController::class, 'reviewClaim'])->name('admin.claims.review');
    Route::post('items/{item}/return', [AdminWebController::class, 'returnItem'])->name('admin.items.return');
    Route::post('flags/{flag}', [AdminWebController::class, 'reviewFlag'])->name('admin.flags.review');
    Route::get('items/{item}/images/{image}', [AdminWebController::class, 'image'])->name('admin.image');
    Route::get('claims/{claim}/evidence/{evidence}', [AdminWebController::class, 'evidence'])->name('admin.evidence');
});

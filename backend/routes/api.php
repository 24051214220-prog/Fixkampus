<?php

use App\Http\Controllers\Api\AdminDashboardController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\FacilityController;
use App\Http\Controllers\Api\ReportController;
use App\Http\Controllers\Api\RoomController;
use Illuminate\Support\Facades\Route;

Route::post('/login', [AuthController::class, 'login']);
Route::post('/register', [AuthController::class, 'register']);

Route::middleware('auth:sanctum')->group(function (): void {
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/profile/avatar', [AuthController::class, 'updateAvatar']);

    // QR Validation & Master Data Read
    Route::get('/rooms/scan/{qr_code}', [RoomController::class, 'scan']);
    Route::get('/facilities/scan/{qr_code}', [FacilityController::class, 'scan']);
    Route::get('/rooms', [RoomController::class, 'index']);
    Route::get('/facilities', [FacilityController::class, 'index']);

    // Reports Shared Read
    Route::get('/reports', [ReportController::class, 'index']);
    Route::get('/reports/{report}', [ReportController::class, 'show']);

    // Mahasiswa Only
    Route::middleware('role:mahasiswa')->group(function (): void {
        Route::post('/reports', [ReportController::class, 'store']);
        Route::post('/reports/{report}/confirm', [ReportController::class, 'confirm']);
        Route::post('/reports/{report}/reopen', [ReportController::class, 'reopen']);
    });

    // Admin Only
    Route::middleware('role:admin')->group(function (): void {
        Route::get('/admin/dashboard', [AdminDashboardController::class, 'index']);

        Route::post('/rooms', [RoomController::class, 'store']);
        Route::put('/rooms/{room}', [RoomController::class, 'update']);
        Route::delete('/rooms/{room}', [RoomController::class, 'destroy']);

        Route::post('/facilities', [FacilityController::class, 'store']);
        Route::put('/facilities/{facility}', [FacilityController::class, 'update']);
        Route::delete('/facilities/{facility}', [FacilityController::class, 'destroy']);

        Route::post('/reports/{report}/verify', [ReportController::class, 'verify']);
        Route::post('/reports/{report}/assign', [ReportController::class, 'assign']);
        Route::post('/reports/{report}/done', [ReportController::class, 'done']);
    });
});

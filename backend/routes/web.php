<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\AdminController;

Route::get('/', function () {
    return redirect('/admin');
});

Route::get('/admin', [AdminController::class, 'index']);
Route::get('/admin/users/{user}/edit', [AdminController::class, 'edit']);
Route::post('/admin/users/{user}/update', [AdminController::class, 'update']);
Route::get('/admin/users/{user}/delete', [AdminController::class, 'delete']);

// App info page
Route::get('/app-info', function () {
    return view('admin.app-info');
});

// App download route
Route::get('/download-app', function () {
    $filePath = public_path('apps/nochat-app.apk');
    
    if (!file_exists($filePath)) {
        abort(404, 'Application file not found');
    }
    
    return response()->download($filePath, 'nochat-app.apk', [
        'Content-Type' => 'application/vnd.android.package-archive',
    ]);
});

// Serve images directly
Route::get('/storage/{path}', function ($path) {
    $filePath = storage_path('app/public/' . $path);
    
    if (!file_exists($filePath)) {
        abort(404, 'Image not found');
    }
    
    return response()->file($filePath);
})->where('path', '.*');

<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\UserController;
use App\Http\Controllers\Api\MessageController;
use App\Http\Controllers\Api\LocationController;
use App\Http\Controllers\Api\UserPrivacyController;
use App\Http\Controllers\Api\ProductController;
use App\Http\Controllers\Api\ImageController;
use App\Http\Controllers\Api\VerificationController;
use App\Http\Controllers\Api\Base64ImageController;

/*
|--------------------------------------------------------------------------
| API Routes
|--------------------------------------------------------------------------
|
| Here is where you can register API routes for your application. These
| routes are loaded by the RouteServiceProvider and all of them will
| be assigned to the "api" middleware group. Make something great!
|
*/

// Public routes
Route::get('/health', function () {
    return response()->json([
        'success' => true,
        'message' => 'API is healthy',
        'timestamp' => now(),
        'version' => '1.0.0'
    ]);
});

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);
Route::post('/anonymous-login', [AuthController::class, 'createAnonymousUser']);

// Protected routes
Route::middleware(['auth:sanctum', 'update.last.seen'])->group(function () {
    // Auth routes
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/convert-to-regular', [AuthController::class, 'convertToRegularAccount']);
    
    // User routes
    Route::get('/users', [UserController::class, 'getAllUsers']);
    Route::get('/users/{id}', [UserController::class, 'getUser']);
    Route::get('/profile', [UserController::class, 'getProfile']);
    Route::put('/profile', [UserController::class, 'updateProfile']);
    Route::post('/profile/upload-image', [UserController::class, 'uploadProfileImage']);
    Route::post('/profile/upload-private-image', [UserController::class, 'uploadPrivateImage']);
    
    // Location routes
    Route::post('/location', [LocationController::class, 'updateLocation']);
    Route::delete('/location', [LocationController::class, 'clearLocation']);
    Route::get('/location', [LocationController::class, 'getMyLocation']);
    Route::get('/users-locations', [LocationController::class, 'getUsersLocations']);
    Route::get('/map-users', [LocationController::class, 'getMapUsers']);
    Route::get('/specific-user/{userId}', [LocationController::class, 'getSpecificUser']);
    
    // Message routes
    Route::post('/messages', [MessageController::class, 'sendMessage']);
    Route::get('/conversations', [MessageController::class, 'getConversations']);
    Route::get('/conversations/{userId}', [MessageController::class, 'getConversation']);
    Route::get('/messages/new/{userId}', [MessageController::class, 'getNewMessages']);
    Route::put('/messages/{messageId}/read', [MessageController::class, 'markAsRead']);
    Route::put('/conversations/{userId}/read', [MessageController::class, 'markConversationAsRead']);
    Route::put('/messages/read/{senderId}', [MessageController::class, 'markMessagesAsRead']);
    Route::put('/messages/delivered/{senderId}', [MessageController::class, 'markMessagesAsDelivered']);
    
// Typing indicator routes
Route::post('/typing-status', [MessageController::class, 'sendTypingStatus']);
Route::get('/typing-indicators/{userId}', [MessageController::class, 'getTypingIndicators']);

// Privacy settings real-time routes
Route::post('/privacy-settings/update', [MessageController::class, 'updatePrivacySettings']);
Route::get('/privacy-settings/updates/{contactId}', [MessageController::class, 'getPrivacySettingsUpdates']);
    Route::get('/messages/status/{contactId}', [MessageController::class, 'getMessageStatus']);
    
    // Message management routes
    Route::put('/messages/{messageId}/edit', [MessageController::class, 'editMessage']);
    Route::delete('/messages/{messageId}/for-everyone', [MessageController::class, 'deleteMessageForEveryone']);
    Route::delete('/conversations/{userId}', [MessageController::class, 'deleteConversation']);
    
    // Block/Unblock routes
    Route::post('/users/{userId}/block', [MessageController::class, 'blockUser']);
    Route::delete('/users/{userId}/block', [MessageController::class, 'unblockUser']);
    
    // Privacy routes
    Route::get('/privacy/{contactId}', [UserPrivacyController::class, 'getSettings']);
    Route::get('/privacy/contact/{contactId}', [UserPrivacyController::class, 'getContactSettings']);
    Route::put('/privacy/my-settings/{contactId}', [UserPrivacyController::class, 'updateMySettings']);
    Route::get('/privacy/their-settings/{contactId}', [UserPrivacyController::class, 'getTheirSettings']);
    
    // Product routes
    Route::apiResource('products', ProductController::class);
    Route::get('/users/{userId}/products', [ProductController::class, 'getUserProducts']);
    Route::get('/products/type/{type}', [ProductController::class, 'getProductsByType']);
    Route::get('/users/{userId}/products/type/{type}', [ProductController::class, 'getUserProductsByType']);
    
    // Image routes
    Route::post('/upload-image', [ImageController::class, 'uploadImage']);
    
    // Base64 Image routes (Alternative solution)
    Route::post('/upload-base64-image', [Base64ImageController::class, 'uploadBase64Image']);
    Route::get('/get-base64-image/{filename}', [Base64ImageController::class, 'getBase64Image']);
    
    // Verification routes
    Route::get('/verification/images', [VerificationController::class, 'getVerificationImages']);
    Route::post('/verification/upload-image', [VerificationController::class, 'uploadVerificationImage']);
    Route::delete('/verification/delete-image/{type}', [VerificationController::class, 'deleteVerificationImage']);
    Route::get('/verification/status', [VerificationController::class, 'getVerificationStatus']);
});

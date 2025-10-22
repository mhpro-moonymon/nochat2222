<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Str;

class VerificationController extends Controller
{
    /**
     * Get user's verification images
     */
    public function getVerificationImages()
    {
        try {
            $user = Auth::user();
            
            return response()->json([
                'success' => true,
                'data' => [
                    'front_id_image' => $user->front_id_image,
                    'back_id_image' => $user->back_id_image,
                ]
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'فشل في جلب صور التحقق: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Upload verification image
     */
    public function uploadVerificationImage(Request $request)
    {
        try {
            $request->validate([
                'verification_image' => 'required|image|mimes:jpeg,png,jpg,gif|max:5120', // 5MB max
                'image_type' => 'required|in:front,back'
            ]);

            $user = Auth::user();
            $imageType = $request->input('image_type');
            $image = $request->file('verification_image');

            // Generate unique filename
            $filename = 'verification_' . $imageType . '_' . $user->id . '_' . time() . '.' . $image->getClientOriginalExtension();
            
            // Store image in storage/app/public/verification
            $path = $image->storeAs('verification', $filename, 'public');

            // Generate image URL - use local server format
            $imageUrl = config('app.url') . '/storage/' . $path;

            // Update user record
            if ($imageType === 'front') {
                // Delete old front image if exists
                if ($user->front_id_image) {
                    $oldPath = str_replace(config('app.url') . '/storage/', '', $user->front_id_image);
                    if (Storage::disk('public')->exists($oldPath)) {
                        Storage::disk('public')->delete($oldPath);
                    }
                }
                $user->front_id_image = $imageUrl;
            } else {
                // Delete old back image if exists
                if ($user->back_id_image) {
                    $oldPath = str_replace(config('app.url') . '/storage/', '', $user->back_id_image);
                    if (Storage::disk('public')->exists($oldPath)) {
                        Storage::disk('public')->delete($oldPath);
                    }
                }
                $user->back_id_image = $imageUrl;
            }

            $user->save();

            return response()->json([
                'success' => true,
                'message' => 'تم رفع الصورة بنجاح',
                'image_url' => $imageUrl
            ]);

        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'message' => 'بيانات غير صحيحة: ' . implode(', ', $e->errors()['verification_image'] ?? [])
            ], 422);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'فشل في رفع الصورة: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Delete verification image
     */
    public function deleteVerificationImage($type)
    {
        try {
            if (!in_array($type, ['front', 'back'])) {
                return response()->json([
                    'success' => false,
                    'message' => 'نوع الصورة غير صحيح'
                ], 400);
            }

            $user = Auth::user();
            
            if ($type === 'front') {
                if ($user->front_id_image) {
                    // Delete file from storage
                    $oldPath = str_replace(config('app.url') . '/storage/', '', $user->front_id_image);
                    if (Storage::disk('public')->exists($oldPath)) {
                        Storage::disk('public')->delete($oldPath);
                    }
                    $user->front_id_image = null;
                }
            } else {
                if ($user->back_id_image) {
                    // Delete file from storage
                    $oldPath = str_replace(config('app.url') . '/storage/', '', $user->back_id_image);
                    if (Storage::disk('public')->exists($oldPath)) {
                        Storage::disk('public')->delete($oldPath);
                    }
                    $user->back_id_image = null;
                }
            }

            $user->save();

            return response()->json([
                'success' => true,
                'message' => 'تم حذف الصورة بنجاح'
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'فشل في حذف الصورة: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get verification status
     */
    public function getVerificationStatus()
    {
        try {
            $user = Auth::user();
            
            $hasFrontImage = !empty($user->front_id_image);
            $hasBackImage = !empty($user->back_id_image);
            $isVerified = $hasFrontImage && $hasBackImage && $user->is_verified;
            
            return response()->json([
                'success' => true,
                'data' => [
                    'has_front_image' => $hasFrontImage,
                    'has_back_image' => $hasBackImage,
                    'is_verified' => $isVerified,
                    'verification_status' => $user->verification_status ?? 'pending'
                ]
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'فشل في جلب حالة التحقق: ' . $e->getMessage()
            ], 500);
        }
    }
}

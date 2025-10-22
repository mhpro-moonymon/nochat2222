<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Str;

class ImageController extends Controller
{
    public function uploadImage(Request $request): JsonResponse
    {
        try {
            // التحقق من أن المستخدم مسجل دخوله
            if (!Auth::check()) {
                return response()->json([
                    'success' => false,
                    'message' => 'يجب تسجيل الدخول أولاً'
                ], 401);
            }

            $request->validate([
                'image' => 'required|image|mimes:jpeg,png,jpg,gif|max:2048',
            ]);

            if ($request->hasFile('image')) {
                $file = $request->file('image');
                $filename = Str::uuid() . '.' . $file->getClientOriginalExtension();
                
                // Store in public/images directory
                $path = $file->storeAs('images', $filename, 'public');
                
                // Get the full URL
                $imageUrl = config('app.url') . '/storage/' . $path;

                return response()->json([
                    'success' => true,
                    'message' => 'تم رفع الصورة بنجاح',
                    'image_url' => $imageUrl,
                ]);
            }

            return response()->json([
                'success' => false,
                'message' => 'لم يتم العثور على صورة',
            ], 400);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'خطأ في رفع الصورة: ' . $e->getMessage(),
            ], 500);
        }
    }
}

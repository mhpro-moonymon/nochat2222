<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Validator;

class Base64ImageController extends Controller
{
    /**
     * Upload image as base64 and return base64 data
     */
    public function uploadBase64Image(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'image' => 'required|string', // base64 string
            'type' => 'required|string|in:profile,private,verification,general'
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors()
            ], 422);
        }

        try {
            $imageData = $request->input('image');
            $type = $request->input('type');
            
            // Remove data:image/jpeg;base64, prefix if exists
            if (strpos($imageData, 'data:image') === 0) {
                $imageData = substr($imageData, strpos($imageData, ',') + 1);
            }
            
            // Decode base64
            $decodedImage = base64_decode($imageData);
            
            if ($decodedImage === false) {
                return response()->json([
                    'success' => false,
                    'message' => 'Invalid base64 image data'
                ], 400);
            }
            
            // Generate unique filename
            $filename = $type . '_' . auth()->id() . '_' . time() . '.jpg';
            $path = 'base64_images/' . $filename;
            
            // Store the image
            Storage::disk('public')->put($path, $decodedImage);
            
            // Return base64 data instead of URL
            return response()->json([
                'success' => true,
                'message' => 'Image uploaded successfully',
                'data' => [
                    'filename' => $filename,
                    'path' => $path,
                    'base64_data' => $imageData, // Return the original base64
                    'size' => strlen($decodedImage)
                ]
            ]);
            
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to upload image: ' . $e->getMessage()
            ], 500);
        }
    }
    
    /**
     * Get image as base64
     */
    public function getBase64Image($filename)
    {
        try {
            $path = 'base64_images/' . $filename;
            
            if (!Storage::disk('public')->exists($path)) {
                return response()->json([
                    'success' => false,
                    'message' => 'Image not found'
                ], 404);
            }
            
            $imageData = Storage::disk('public')->get($path);
            $base64 = base64_encode($imageData);
            
            return response()->json([
                'success' => true,
                'data' => [
                    'base64_data' => $base64,
                    'mime_type' => 'image/jpeg'
                ]
            ]);
            
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to get image: ' . $e->getMessage()
            ], 500);
        }
    }
}

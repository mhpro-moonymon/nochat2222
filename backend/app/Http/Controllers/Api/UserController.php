<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Hash;

class UserController extends Controller
{
    /**
     * Update user profile
     */
    public function updateProfile(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'nickname' => 'nullable|string|max:255',
            'gender' => 'nullable|string|in:male,female',
            'username' => 'nullable|string|max:50|unique:users,username,' . $request->user()->id,
            'age' => 'nullable|integer|min:1|max:120',
            'height' => 'nullable|numeric|min:50|max:300', // in cm
            'weight' => 'nullable|numeric|min:20|max:500', // in kg
            'bio' => 'nullable|string|max:1000',
            'location_name' => 'nullable|string|max:255',
            'phone' => 'nullable|string|max:20',
            'email' => 'nullable|string|email|max:255|unique:users,email,' . $request->user()->id,
            'password' => 'nullable|string|min:8',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation errors',
                'errors' => $validator->errors()
            ], 422);
        }

        $user = $request->user();
        
        // Prepare update data
        $updateData = $request->only([
            'nickname', 'gender', 'username', 'age', 'height', 'weight', 'bio', 'location_name', 'phone', 'email'
        ]);
        
        // Hash password if provided
        if ($request->has('password') && !empty($request->password)) {
            $updateData['password'] = Hash::make($request->password);
        }
        
        $user->update($updateData);

        return response()->json([
            'success' => true,
            'message' => 'Profile updated successfully',
            'data' => $user
        ]);
    }

    /**
     * Get user profile
     */
    public function getProfile(Request $request)
    {
        $user = $request->user();
        
        // Get base64 data for profile image if exists
        if ($user->profile_image) {
            $user->profile_image_base64 = $this->getImageBase64($user->profile_image);
        }
        
        // Get base64 data for private images if exist
        if ($user->private_image_1) {
            $user->private_image_1_base64 = $this->getImageBase64($user->private_image_1);
        }
        if ($user->private_image_2) {
            $user->private_image_2_base64 = $this->getImageBase64($user->private_image_2);
        }
        if ($user->private_image_3) {
            $user->private_image_3_base64 = $this->getImageBase64($user->private_image_3);
        }
        if ($user->private_image_4) {
            $user->private_image_4_base64 = $this->getImageBase64($user->private_image_4);
        }
        
        return response()->json([
            'success' => true,
            'data' => $user
        ]);
    }

    /**
     * Get all users
     */
    public function getAllUsers(Request $request)
    {
        // Update users who haven't been seen for more than 5 minutes to offline
        \App\Models\User::where('last_seen', '<', now()->subMinutes(5))
            ->update(['is_online' => false]);

        $currentUserId = $request->user()->id;
        
        // Get blocked user IDs
        $blockedUserIds = \App\Models\UserBlock::where('user_id', $currentUserId)
            ->pluck('blocked_user_id')
            ->toArray();
        
        // Get users who blocked current user
        $blockedByUserIds = \App\Models\UserBlock::where('blocked_user_id', $currentUserId)
            ->pluck('user_id')
            ->toArray();
        
        // Combine all blocked user IDs
        $allBlockedUserIds = array_merge($blockedUserIds, $blockedByUserIds);
        
        $users = \App\Models\User::where('id', '!=', $currentUserId)
            ->whereNotIn('id', $allBlockedUserIds)
            ->select('id', 'name', 'nickname', 'age', 'height', 'weight', 'bio', 'is_online', 'last_seen', 'private_image_1', 'private_image_2', 'private_image_3', 'private_image_4')
            ->get();

        // Add product statistics and apply privacy settings to each user
        $users->each(function ($user) use ($currentUserId) {
            // Add product statistics
            $user->posts_count = \App\Models\Product::where('user_id', $user->id)
                ->where('type', 'post')
                ->count();
            $user->products_count = \App\Models\Product::where('user_id', $user->id)
                ->where('type', 'product')
                ->count();
            $user->services_count = \App\Models\Product::where('user_id', $user->id)
                ->where('type', 'service')
                ->count();
            $user->offers_count = \App\Models\Product::where('user_id', $user->id)
                ->where('type', 'offer')
                ->count();

            // Apply online status privacy settings
            $privacySettings = \App\Models\UserPrivacySettings::where('user_id', $user->id)
                ->where('contact_id', $currentUserId)
                ->first();

            // If privacy settings exist and online status is disabled, hide online status
            if ($privacySettings && !$privacySettings->grant_online_status) {
                $user->is_online = false;
                $user->last_seen = null;
            }

            // Apply private images privacy settings
            if ($privacySettings && !$privacySettings->grant_private_images) {
                $user->private_image_1 = null;
                $user->private_image_2 = null;
                $user->private_image_3 = null;
                $user->private_image_4 = null;
            } else {
            // Get base64 data for private images if they exist and privacy is granted
            if ($user->private_image_1) {
                $user->private_image_1_base64 = $this->getImageBase64($user->private_image_1);
            }
            if ($user->private_image_2) {
                $user->private_image_2_base64 = $this->getImageBase64($user->private_image_2);
            }
            if ($user->private_image_3) {
                $user->private_image_3_base64 = $this->getImageBase64($user->private_image_3);
            }
            if ($user->private_image_4) {
                $user->private_image_4_base64 = $this->getImageBase64($user->private_image_4);
            }
            }
        });

        return response()->json([
            'success' => true,
            'data' => $users
        ]);
    }

    /**
     * Get user by ID
     */
    public function getUser(Request $request, $id)
    {
        $user = \App\Models\User::where('id', $id)
            ->where('id', '!=', $request->user()->id)
            ->select('id', 'name', 'nickname', 'age', 'height', 'weight', 'bio', 'is_online', 'last_seen')
            ->first();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'User not found'
            ], 404);
        }

        // Add product statistics
        $user->posts_count = \App\Models\Product::where('user_id', $user->id)
            ->where('type', 'post')
            ->count();
        $user->products_count = \App\Models\Product::where('user_id', $user->id)
            ->where('type', 'product')
            ->count();
        $user->services_count = \App\Models\Product::where('user_id', $user->id)
            ->where('type', 'service')
            ->count();
        $user->offers_count = \App\Models\Product::where('user_id', $user->id)
            ->where('type', 'offer')
            ->count();

        return response()->json([
            'success' => true,
            'data' => $user
        ]);
    }

    /**
     * Upload profile image
     */
    public function uploadProfileImage(Request $request)
    {
        if (!Auth::check()) {
            return response()->json([
                'success' => false,
                'message' => 'Unauthorized'
            ], 401);
        }

        if (!$request->hasFile('profile_image')) {
            return response()->json([
                'success' => false,
                'message' => 'No image file provided'
            ], 400);
        }

        try {
            $user = $request->user();
            
            // Delete old profile image if exists
            if ($user->profile_image) {
                $oldImagePath = public_path('storage/' . $user->profile_image);
                if (file_exists($oldImagePath)) {
                    unlink($oldImagePath);
                }
            }

            // Store new image
            $image = $request->file('profile_image');
            $imageName = 'profile_' . $user->id . '_' . time() . '.' . $image->getClientOriginalExtension();
            $imagePath = $image->storeAs('profile_images', $imageName, 'public');

            // Update user profile image
            $user->update(['profile_image' => $imagePath]);

            // Copy image to public directory for serving
            exec('/Users/ayham/development/m-apps/nochat2222/backend/update_images.sh');
       
            $imageUrl = config('app.url') . '/storage/' . $imagePath;

            return response()->json([
                'success' => true,
                'message' => 'Profile image uploaded successfully',
                'image_url' => $imageUrl
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to upload profile image: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Upload private image
     */
    public function uploadPrivateImage(Request $request)
    {
        if (!Auth::check()) {
            return response()->json([
                'success' => false,
                'message' => 'Unauthorized'
            ], 401);
        }

        if (!$request->hasFile('private_image')) {
            return response()->json([
                'success' => false,
                'message' => 'No image file provided'
            ], 400);
        }

        $imageIndex = $request->input('image_index', 0);
        if ($imageIndex < 0 || $imageIndex > 3) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid image index'
            ], 400);
        }

        try {
            $user = $request->user();
            
            // Delete old private image if exists
            $fieldName = 'private_image_' . ($imageIndex + 1);
            if ($user->$fieldName) {
                $oldImagePath = public_path('storage/' . $user->$fieldName);
                if (file_exists($oldImagePath)) {
                    unlink($oldImagePath);
                }
            }

            // Store new image
            $image = $request->file('private_image');
            $imageName = 'private_' . $user->id . '_' . ($imageIndex + 1) . '_' . time() . '.' . $image->getClientOriginalExtension();
            $imagePath = $image->storeAs('private_images', $imageName, 'public');

            // Update user private image
            $user->update([$fieldName => $imagePath]);

            // Copy image to public directory for serving
            exec('/Users/ayham/development/m-apps/nochat2222/backend/update_images.sh');
            
            $imageUrl = config('app.url') . '/storage/' . $imagePath;

            return response()->json([
                'success' => true,
                'message' => 'Private image uploaded successfully',
                'image_url' => $imageUrl
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to upload private image: ' . $e->getMessage()
            ], 500);
        }
    }
    
    /**
     * Get image as base64
     */
    private function getImageBase64($imagePath)
    {
        try {
            if (\Storage::disk('public')->exists($imagePath)) {
                $imageData = \Storage::disk('public')->get($imagePath);
                return base64_encode($imageData);
            }
        } catch (\Exception $e) {
            // Log error if needed
        }
        return null;
    }

}

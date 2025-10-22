<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class LocationController extends Controller
{
    /**
     * Update user location
     */
    public function updateLocation(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'latitude' => 'required|numeric|between:-90,90',
            'longitude' => 'required|numeric|between:-180,180',
            'location_name' => 'nullable|string|max:255',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors()
            ], 422);
        }

        $user = $request->user();
        $user->update([
            'latitude' => $request->latitude,
            'longitude' => $request->longitude,
            'location_name' => $request->location_name,
            'last_seen' => now(),
            'is_online' => true,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Location updated successfully',
            'data' => [
                'latitude' => $user->latitude,
                'longitude' => $user->longitude,
                'location_name' => $user->location_name,
            ]
        ]);
    }

    /**
     * Clear user location
     */
    public function clearLocation(Request $request)
    {
        $user = $request->user();
        $user->update([
            'latitude' => null,
            'longitude' => null,
            'location_name' => null,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Location cleared successfully'
        ]);
    }

    /**
     * Get current user location
     */
    public function getMyLocation(Request $request)
    {
        $user = $request->user();
        
        return response()->json([
            'success' => true,
            'data' => [
                'latitude' => $user->latitude,
                'longitude' => $user->longitude,
                'location_name' => $user->location_name,
            ]
        ]);
    }

    /**
     * Get users locations
     */
    public function getUsersLocations(Request $request)
    {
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
            ->whereNotNull('latitude')
            ->whereNotNull('longitude')
            ->select('id', 'name', 'nickname', 'age', 'height', 'weight', 'bio', 'latitude', 'longitude', 'location_name', 'is_online', 'last_seen', 'profile_image', 'private_image_1', 'private_image_2', 'private_image_3', 'private_image_4')
            ->get();

        // Add product statistics and apply privacy settings to each user
        $users->each(function ($user) use ($currentUserId) {
            // Get base64 data for profile image if exists
            if ($user->profile_image) {
                $user->profile_image_base64 = $this->getImageBase64($user->profile_image);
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
     * Get map users
     */
    public function getMapUsers(Request $request)
    {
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
            ->whereNotNull('latitude')
            ->whereNotNull('longitude')
            ->select('id', 'name', 'nickname', 'age', 'height', 'weight', 'bio', 'latitude', 'longitude', 'location_name', 'is_online', 'last_seen', 'profile_image', 'private_image_1', 'private_image_2', 'private_image_3', 'private_image_4')
            ->get();

        // Add product statistics and apply privacy settings to each user
        $users->each(function ($user) use ($currentUserId) {
            // Get base64 data for profile image if exists
            if ($user->profile_image) {
                $user->profile_image_base64 = $this->getImageBase64($user->profile_image);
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
     * Get specific user
     */
    public function getSpecificUser(Request $request, $userId)
    {
        $currentUserId = $request->user()->id;
        
        // Check if user is blocked
        $isBlocked = \App\Models\UserBlock::where('user_id', $currentUserId)
            ->where('blocked_user_id', $userId)
            ->exists();
        
        if ($isBlocked) {
            return response()->json([
                'success' => false,
                'message' => 'User not found'
            ], 404);
        }
        
        $user = \App\Models\User::where('id', $userId)
            ->where('id', '!=', $currentUserId)
            ->whereNotNull('latitude')
            ->whereNotNull('longitude')
            ->select('id', 'name', 'nickname', 'age', 'height', 'weight', 'bio', 'latitude', 'longitude', 'location_name', 'is_online', 'last_seen', 'profile_image', 'private_image_1', 'private_image_2', 'private_image_3', 'private_image_4')
            ->first();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'User not found'
            ], 404);
        }

        // Get base64 data for profile image if exists
        if ($user->profile_image) {
            $user->profile_image_base64 = $this->getImageBase64($user->profile_image);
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

        // Apply privacy settings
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

        return response()->json([
            'success' => true,
            'data' => $user
        ]);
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
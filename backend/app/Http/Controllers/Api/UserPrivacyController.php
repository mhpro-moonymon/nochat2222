<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\UserPrivacySettings;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class UserPrivacyController extends Controller
{
    /**
     * Get privacy settings for a specific contact
     */
    public function getSettings(Request $request, $contactId): JsonResponse
    {
        $userId = $request->user()->id;
        $contactId = (int) $contactId;

        // Don't allow privacy settings with self
        if ($userId === $contactId) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot set privacy settings with yourself'
            ], 400);
        }

        $settings = UserPrivacySettings::where('user_id', $userId)
            ->where('contact_id', $contactId)
            ->first();

        if (!$settings) {
            // Return default settings without creating them in database
            $settings = new UserPrivacySettings([
                'user_id' => $userId,
                'contact_id' => $contactId,
                'grant_online_status' => true,
                'grant_read_receipts' => false,  // قراءة الرسالة مطفئ افتراضياً
                'grant_delivery_receipts' => false,  // استلام الرسالة مطفئ افتراضياً
                'grant_private_images' => false,  // الصور الخاصة مطفئ افتراضياً
                'receive_online_status' => true,
                'receive_read_receipts' => true,
                'receive_delivery_receipts' => true,
                'receive_private_images' => true,
            ]);
        }

        return response()->json([
            'success' => true,
            'data' => $settings
        ]);
    }

    /**
     * Get privacy settings that the contact grants to the current user
     */
    public function getContactSettings(Request $request, $contactId): JsonResponse
    {
        $userId = $request->user()->id;
        $contactId = (int) $contactId;

        // Don't allow privacy settings with self
        if ($userId === $contactId) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot get privacy settings with yourself'
            ], 400);
        }

        // Get what the contact grants to the current user
        $settings = UserPrivacySettings::where('user_id', $contactId)
            ->where('contact_id', $userId)
            ->first();

        if (!$settings) {
            // Return default settings - what the contact grants to current user
            $defaultSettings = [
                'user_id' => $contactId,
                'contact_id' => $userId,
                'grant_online_status' => true,
                'grant_read_receipts' => false,  // قراءة الرسالة مطفئ افتراضياً
                'grant_delivery_receipts' => false,  // استلام الرسالة مطفئ افتراضياً
                'grant_private_images' => false,  // الصور الخاصة مطفئ افتراضياً
                'receive_online_status' => true,
                'receive_read_receipts' => true,
                'receive_delivery_receipts' => true,
                'receive_private_images' => true,
            ];
        } else {
            // Map the actual settings to what the frontend expects
            $defaultSettings = [
                'user_id' => $settings->user_id,
                'contact_id' => $settings->contact_id,
                'grant_online_status' => $settings->grant_online_status,
                'grant_read_receipts' => $settings->grant_read_receipts,
                'grant_delivery_receipts' => $settings->grant_delivery_receipts,
                'grant_private_images' => $settings->grant_private_images,
                'receive_online_status' => $settings->grant_online_status, // Map grant_* to receive_*
                'receive_read_receipts' => $settings->grant_read_receipts, // Map grant_* to receive_*
                'receive_delivery_receipts' => $settings->grant_delivery_receipts, // Map grant_* to receive_*
                'receive_private_images' => $settings->grant_private_images, // Map grant_* to receive_*
                'created_at' => $settings->created_at,
                'updated_at' => $settings->updated_at,
            ];
        }

        return response()->json([
            'success' => true,
            'data' => $defaultSettings
        ]);
    }

    /**
     * Update my privacy settings (what I grant to the contact)
     */
    public function updateMySettings(Request $request, $contactId): JsonResponse
    {
        $userId = $request->user()->id;
        $contactId = (int) $contactId;

        \Log::info("updateMySettings called with userId: $userId, contactId: $contactId");
        \Log::info("Request data: " . json_encode($request->all()));

        // Don't allow privacy settings with self
        if ($userId === $contactId) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot set privacy settings with yourself'
            ], 400);
        }

        $settings = UserPrivacySettings::where('user_id', $userId)
            ->where('contact_id', $contactId)
            ->first();

        if (!$settings) {
            $settings = UserPrivacySettings::create([
                'user_id' => $userId,
                'contact_id' => $contactId,
                'grant_online_status' => $request->input('grant_online_status', true),
                'grant_read_receipts' => $request->input('grant_read_receipts', false),  // قراءة الرسالة مطفئ افتراضياً
                'grant_delivery_receipts' => $request->input('grant_delivery_receipts', false),  // استلام الرسالة مطفئ افتراضياً
                'grant_private_images' => $request->input('grant_private_images', false),  // الصور الخاصة مطفئ افتراضياً
                'receive_online_status' => true,
                'receive_read_receipts' => true,
                'receive_delivery_receipts' => true,
                'receive_private_images' => true,
            ]);
        } else {
            // Use raw SQL to ensure boolean values are saved correctly
            $updateFields = [];
            $params = [];
            
            if ($request->has('grant_online_status')) {
                $value = $request->input('grant_online_status') ? 1 : 0;
                \Log::info("Updating grant_online_status to: $value");
                $updateFields[] = "grant_online_status = ?";
                $params[] = $value;
            }
            if ($request->has('grant_read_receipts')) {
                $value = $request->input('grant_read_receipts') ? 1 : 0;
                \Log::info("Updating grant_read_receipts to: $value");
                $updateFields[] = "grant_read_receipts = ?";
                $params[] = $value;
            }
            if ($request->has('grant_delivery_receipts')) {
                $value = $request->input('grant_delivery_receipts') ? 1 : 0;
                \Log::info("Updating grant_delivery_receipts to: $value");
                $updateFields[] = "grant_delivery_receipts = ?";
                $params[] = $value;
            }
            if ($request->has('grant_private_images')) {
                $value = $request->input('grant_private_images') ? 1 : 0;
                \Log::info("Updating grant_private_images to: $value");
                $updateFields[] = "grant_private_images = ?";
                $params[] = $value;
            }
            
            if (!empty($updateFields)) {
                $updateFields[] = "updated_at = ?";
                $params[] = now();
                $params[] = $settings->id;
                
                $sql = "UPDATE user_privacy_settings SET " . implode(", ", $updateFields) . " WHERE id = ?";
                \Log::info("Executing SQL: $sql with params: " . json_encode($params));
                
                $result = \DB::update($sql, $params);
                \Log::info("SQL update result: $result");
                
                // Refresh the model from database
                $settings->refresh();
                \Log::info("Settings refreshed. Final values: grant_online_status=" . ($settings->grant_online_status ? 'true' : 'false'));
            }
        }

        return response()->json([
            'success' => true,
            'data' => $settings,
            'message' => 'Privacy settings updated successfully'
        ]);
    }

    /**
     * Get their privacy settings (what they grant to me)
     */
    public function getTheirSettings(Request $request, $contactId): JsonResponse
    {
        $userId = $request->user()->id;
        $contactId = (int) $contactId;

        // Don't allow privacy settings with self
        if ($userId === $contactId) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot set privacy settings with yourself'
            ], 400);
        }

        $settings = UserPrivacySettings::where('user_id', $contactId)
            ->where('contact_id', $userId)
            ->first();

        if (!$settings) {
            // Return default settings - map grant_* to receive_* for the frontend
            $defaultSettings = [
                'user_id' => $contactId,
                'contact_id' => $userId,
                'grant_online_status' => true,
                'grant_read_receipts' => false,  // قراءة الرسالة مطفئ افتراضياً
                'grant_delivery_receipts' => false,  // استلام الرسالة مطفئ افتراضياً
                'grant_private_images' => false,  // الصور الخاصة مطفئ افتراضياً
                'receive_online_status' => true,
                'receive_read_receipts' => true,
                'receive_delivery_receipts' => true,
                'receive_private_images' => true,
            ];
        } else {
            // Map the actual settings to what the frontend expects
            $defaultSettings = [
                'user_id' => $settings->user_id,
                'contact_id' => $settings->contact_id,
                'grant_online_status' => $settings->grant_online_status,
                'grant_read_receipts' => $settings->grant_read_receipts,
                'grant_delivery_receipts' => $settings->grant_delivery_receipts,
                'grant_private_images' => $settings->grant_private_images,
                'receive_online_status' => $settings->grant_online_status, // Map grant_* to receive_*
                'receive_read_receipts' => $settings->grant_read_receipts, // Map grant_* to receive_*
                'receive_delivery_receipts' => $settings->grant_delivery_receipts, // Map grant_* to receive_*
                'receive_private_images' => $settings->grant_private_images, // Map grant_* to receive_*
                'created_at' => $settings->created_at,
                'updated_at' => $settings->updated_at,
            ];
        }

        return response()->json([
            'success' => true,
            'data' => $defaultSettings
        ]);
    }
}
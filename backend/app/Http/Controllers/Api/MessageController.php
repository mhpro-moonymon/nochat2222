<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Message;
use App\Models\User;
use App\Models\UserPrivacySettings;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class MessageController extends Controller
{
    /**
     * Send a message
     */
    public function sendMessage(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'receiver_id' => 'required|exists:users,id',
            'message' => 'required|string|max:1000',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation errors',
                'errors' => $validator->errors()
            ], 422);
        }

        $currentUserId = $request->user()->id;
        $receiverId = $request->receiver_id;
        
        // Check if user is blocked
        $isBlocked = \App\Models\UserBlock::where('user_id', $currentUserId)
            ->where('blocked_user_id', $receiverId)
            ->exists();
        
        $isBlockedBy = \App\Models\UserBlock::where('user_id', $receiverId)
            ->where('blocked_user_id', $currentUserId)
            ->exists();
        
        if ($isBlocked || $isBlockedBy) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot send message to blocked user'
            ], 403);
        }

        $message = Message::create([
            'sender_id' => $request->user()->id,
            'receiver_id' => $request->receiver_id,
            'message' => $request->message,
            'status' => 'sent',
        ]);

        $message->load(['sender', 'receiver']);

        return response()->json([
            'success' => true,
            'message' => 'Message sent successfully',
            'data' => $message
        ], 201);
    }

    /**
     * Get conversation between two users
     */
    public function getConversation(Request $request, $userId)
    {
        $currentUserId = $request->user()->id;
        
        // Check if user is blocked
        $isBlocked = \App\Models\UserBlock::where('user_id', $currentUserId)
            ->where('blocked_user_id', $userId)
            ->exists();
        
        $isBlockedBy = \App\Models\UserBlock::where('user_id', $userId)
            ->where('blocked_user_id', $currentUserId)
            ->exists();
        
        if ($isBlocked || $isBlockedBy) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot access conversation with blocked user'
            ], 403);
        }
        
        // Ensure privacy settings exist for both users
        $this->ensurePrivacySettingsExist($currentUserId, $userId);
        $this->ensurePrivacySettingsExist($userId, $currentUserId);
        
        $messages = Message::where(function ($query) use ($request, $userId) {
            $query->where('sender_id', $request->user()->id)
                  ->where('receiver_id', $userId);
        })->orWhere(function ($query) use ($request, $userId) {
            $query->where('sender_id', $userId)
                  ->where('receiver_id', $request->user()->id);
        })
        ->with(['sender', 'receiver'])
        ->orderBy('created_at', 'asc')
        ->get();

        \Log::info("getConversation: Found " . $messages->count() . " messages for user {$currentUserId} with contact {$userId}");

        return response()->json([
            'success' => true,
            'data' => $messages
        ]);
    }

    /**
     * Get all conversations for current user
     */
    public function getConversations(Request $request)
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
        
        $conversations = Message::where('sender_id', $currentUserId)
            ->orWhere('receiver_id', $currentUserId)
            ->with(['sender', 'receiver'])
            ->orderBy('created_at', 'desc')
            ->get()
            ->groupBy(function ($message) use ($request) {
                return $message->sender_id == $request->user()->id 
                    ? $message->receiver_id 
                    : $message->sender_id;
            })
            ->filter(function ($messages, $userId) use ($allBlockedUserIds) {
                // Filter out conversations with blocked users
                return !in_array($userId, $allBlockedUserIds);
            })
            ->map(function ($messages) use ($request) {
                $latestMessage = $messages->first();
                $otherUser = $latestMessage->sender_id == $request->user()->id 
                    ? $latestMessage->receiver 
                    : $latestMessage->sender;
                
                $currentUserId = $request->user()->id;
                
                // Apply online status privacy settings
                $privacySettings = \App\Models\UserPrivacySettings::where('user_id', $otherUser->id)
                    ->where('contact_id', $currentUserId)
                    ->first();

                // If privacy settings exist and online status is disabled, hide online status
                if ($privacySettings && !$privacySettings->grant_online_status) {
                    $otherUser->is_online = false;
                    $otherUser->last_seen = null;
                }
                
                return [
                    'user' => $otherUser,
                    'latest_message' => $latestMessage,
                    'unread_count' => $messages->where('receiver_id', $request->user()->id)
                        ->where('status', '!=', 'read')
                        ->count(),
                ];
            })
            ->values();

        return response()->json([
            'success' => true,
            'data' => $conversations
        ]);
    }

    /**
     * Mark message as read
     */
    public function markAsRead(Request $request, $messageId)
    {
        $message = Message::where('id', $messageId)
            ->where('receiver_id', $request->user()->id)
            ->first();

        if (!$message) {
            return response()->json([
                'success' => false,
                'message' => 'Message not found'
            ], 404);
        }

        $message->update(['status' => 'read']);

        return response()->json([
            'success' => true,
            'message' => 'Message marked as read',
            'data' => $message
        ]);
    }

    /**
     * Mark all messages from a user as read
     */
    public function markConversationAsRead(Request $request, $userId)
    {
        $currentUserId = $request->user()->id;

        // Check if sender allows read receipts (sender's settings for current user)
        $privacySettings = UserPrivacySettings::where('user_id', $userId)
            ->where('contact_id', $currentUserId)
            ->first();

        // Mark messages as read only if read receipts are enabled
        if (!$privacySettings || $privacySettings->grant_read_receipts) {
            Message::where('sender_id', $userId)
                ->where('receiver_id', $currentUserId)
                ->update(['status' => 'read']);
        }

        return response()->json([
            'success' => true,
            'message' => 'Conversation marked as read'
        ]);
    }

    /**
     * Get new messages for real-time updates
     */
    public function getNewMessages(Request $request, $userId)
    {
        $currentUserId = $request->user()->id;
        
        // Ensure privacy settings exist for both users
        $this->ensurePrivacySettingsExist($currentUserId, $userId);
        $this->ensurePrivacySettingsExist($userId, $currentUserId);
        
        // Get messages sent to current user in the last 5 minutes
        $newMessages = Message::where('receiver_id', $currentUserId)
            ->where('sender_id', $userId)
            ->where('created_at', '>=', now()->subMinutes(5))
            ->where('status', 'sent')
            ->with(['sender', 'receiver'])
            ->orderBy('created_at', 'desc')
            ->get();

        // Don't automatically mark as delivered here
        // Delivery receipts should be sent only when user opens the app
        // This endpoint is called every 2 seconds for real-time updates

        return response()->json([
            'success' => true,
            'data' => $newMessages
        ]);
    }

    /**
     * Mark messages as delivered (when user opens the app)
     */
    public function markMessagesAsDelivered(Request $request, $senderId)
    {
        $currentUserId = $request->user()->id;

        // Check if receiver allows delivery receipts (receiver's settings for sender)
        $privacySettings = UserPrivacySettings::where('user_id', $currentUserId)
            ->where('contact_id', $senderId)
            ->first();

        // Debug logging
        \Log::info("markMessagesAsDelivered: currentUserId=$currentUserId, senderId=$senderId");
        \Log::info("Privacy settings: " . ($privacySettings ? "found" : "not found"));
        if ($privacySettings) {
            \Log::info("Delivery receipts enabled: " . ($privacySettings->grant_delivery_receipts ? 'true' : 'false'));
        }

        // Check if the sender is currently online before marking as delivered
        $sender = \App\Models\User::find($senderId);
        $isSenderOnline = $sender && $sender->is_online && 
                         $sender->last_seen && 
                         $sender->last_seen->diffInMinutes(now()) <= 5;

        \Log::info("Sender online status: " . ($isSenderOnline ? 'online' : 'offline'));

        // Check if delivery receipts are disabled (like read receipts)
        if ($privacySettings && !$privacySettings->grant_delivery_receipts) {
            \Log::info("Delivery receipts disabled, not updating messages");
            return response()->json([
                'success' => false,
                'message' => 'Delivery receipts are disabled for this contact'
            ]);
        }

        // Check if the sender is currently online before marking as delivered
        if (!$isSenderOnline) {
            \Log::info("Sender offline, not updating messages");
            return response()->json([
                'success' => false,
                'message' => 'Sender is offline'
            ]);
        }

        // Mark messages as delivered
        $updated = Message::where('receiver_id', $currentUserId)
            ->where('sender_id', $senderId)
            ->where('status', 'sent')
            ->update(['status' => 'delivered']);
        \Log::info("Updated $updated messages to delivered");

        return response()->json([
            'success' => true,
            'message' => 'Messages marked as delivered'
        ]);
    }

    /**
     * Mark messages as read by sender
     */
    public function markMessagesAsRead(Request $request, $senderId)
    {
        $currentUserId = $request->user()->id;

        // Check if receiver allows read receipts (receiver's settings for sender)
        $privacySettings = UserPrivacySettings::where('user_id', $currentUserId)
            ->where('contact_id', $senderId)
            ->first();

        // Debug logging
        \Log::info("markMessagesAsRead: currentUserId=$currentUserId, senderId=$senderId");
        \Log::info("Privacy settings: " . ($privacySettings ? "found" : "not found"));
        if ($privacySettings) {
            \Log::info("Read receipts enabled: " . ($privacySettings->grant_read_receipts ? 'true' : 'false'));
        }

        if ($privacySettings && !$privacySettings->grant_read_receipts) {
            \Log::info("Read receipts disabled, not updating messages");
            return response()->json([
                'success' => false,
                'message' => 'Read receipts are disabled for this contact'
            ]);
        }

        // Mark messages as read
        $updated = Message::where('receiver_id', $currentUserId)
            ->where('sender_id', $senderId)
            ->where('status', 'delivered')
            ->update(['status' => 'read']);
        \Log::info("Updated $updated messages to read");

        return response()->json([
            'success' => true,
            'message' => 'Messages marked as read'
        ]);
    }

    /**
     * Edit a message
     */
    public function editMessage(Request $request, $messageId)
    {
        $currentUserId = $request->user()->id;
        
        $message = Message::where('id', $messageId)
            ->where('sender_id', $currentUserId) // Only sender can edit
            ->where('is_deleted_for_everyone', false) // Can't edit deleted messages
            ->first();

        if (!$message) {
            return response()->json([
                'success' => false,
                'message' => 'Message not found or you cannot edit this message'
            ], 404);
        }

        $request->validate([
            'message' => 'required|string|max:1000',
        ]);

        // Store original message if this is the first edit
        if (!$message->is_edited) {
            $message->original_message = $message->message;
        }

        $message->update([
            'message' => $request->message,
            'is_edited' => true,
            'edited_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Message edited successfully',
            'data' => $message->load(['sender', 'receiver'])
        ]);
    }


    /**
     * Delete message for everyone (only sender can do this)
     */
    public function deleteMessageForEveryone(Request $request, $messageId)
    {
        $currentUserId = $request->user()->id;
        \Log::info("deleteMessageForEveryone called: messageId=$messageId, currentUserId=$currentUserId");
        
        $message = Message::where('id', $messageId)
            ->where('sender_id', $currentUserId) // Only sender can delete for everyone
            ->where('is_deleted_for_everyone', false)
            ->first();

        if (!$message) {
            return response()->json([
                'success' => false,
                'message' => 'Message not found or you cannot delete this message for everyone'
            ], 404);
        }

        $message->delete();

        \Log::info("Message {$messageId} permanently deleted from database");

        return response()->json([
            'success' => true,
            'message' => 'Message deleted for everyone'
        ]);
    }

    /**
     * Delete entire conversation (all messages between two users)
     */
    public function deleteConversation(Request $request, $userId)
    {
        $currentUserId = $request->user()->id;
        
        \Log::info("deleteConversation called: currentUserId=$currentUserId, targetUserId=$userId");
        
        // Delete all messages between current user and target user
        $deletedCount = Message::where(function ($query) use ($currentUserId, $userId) {
            $query->where('sender_id', $currentUserId)
                  ->where('receiver_id', $userId);
        })->orWhere(function ($query) use ($currentUserId, $userId) {
            $query->where('sender_id', $userId)
                  ->where('receiver_id', $currentUserId);
        })->delete();

        \Log::info("deleteConversation: Deleted $deletedCount messages from conversation between user $currentUserId and user $userId");

        return response()->json([
            'success' => true,
            'message' => 'Conversation deleted successfully',
            'deleted_count' => $deletedCount
        ]);
    }

    /**
     * Send typing status
     */
    public function sendTypingStatus(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'recipient_id' => 'required|exists:users,id',
            'is_typing' => 'required|boolean',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation errors',
                'errors' => $validator->errors()
            ], 422);
        }

        $currentUserId = $request->user()->id;
        $recipientId = $request->recipient_id;
        $isTyping = $request->is_typing;

        // Check if user is blocked
        $isBlocked = \App\Models\UserBlock::where('user_id', $currentUserId)
            ->where('blocked_user_id', $recipientId)
            ->exists();
        
        $isBlockedBy = \App\Models\UserBlock::where('user_id', $recipientId)
            ->where('blocked_user_id', $currentUserId)
            ->exists();
        
        if ($isBlocked || $isBlockedBy) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot send typing status to blocked user'
            ], 403);
        }

        // Store typing status in cache with 10 seconds expiration
        $cacheKey = "typing_status_{$currentUserId}_{$recipientId}";
        
        \Log::info("sendTypingStatus: currentUserId=$currentUserId, recipientId=$recipientId, isTyping=$isTyping, cacheKey=$cacheKey");
        
        if ($isTyping) {
            $typingData = [
                'user_id' => $currentUserId,
                'user_name' => $request->user()->name,
                'user_nickname' => $request->user()->nickname,
                'is_typing' => true,
                'timestamp' => now()->toISOString(),
            ];
            \Cache::put($cacheKey, $typingData, 10); // 10 seconds
            \Log::info("sendTypingStatus: stored typing data in cache: " . json_encode($typingData));
        } else {
            \Cache::forget($cacheKey);
            \Log::info("sendTypingStatus: removed typing data from cache");
        }

        return response()->json([
            'success' => true,
            'message' => 'Typing status updated successfully'
        ]);
    }

    /**
     * Get typing indicators for a user
     */
    public function getTypingIndicators(Request $request, $userId)
    {
        $currentUserId = $request->user()->id;

        // Check if user is blocked
        $isBlocked = \App\Models\UserBlock::where('user_id', $currentUserId)
            ->where('blocked_user_id', $userId)
            ->exists();
        
        $isBlockedBy = \App\Models\UserBlock::where('user_id', $userId)
            ->where('blocked_user_id', $currentUserId)
            ->exists();
        
        if ($isBlocked || $isBlockedBy) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot access typing indicators for blocked user'
            ], 403);
        }

        // Get typing status from cache
        // The cache key should be: typing_status_{senderId}_{recipientId}
        // So we need: typing_status_{$userId}_{$currentUserId}
        $cacheKey = "typing_status_{$userId}_{$currentUserId}";
        $typingData = \Cache::get($cacheKey);

        \Log::info("getTypingIndicators: currentUserId=$currentUserId, userId=$userId, cacheKey=$cacheKey");
        \Log::info("getTypingIndicators: typingData from cache: " . json_encode($typingData));

        $indicators = [];
        if ($typingData && $typingData['is_typing']) {
            $indicators[] = $typingData;
            \Log::info("getTypingIndicators: found typing indicator: " . json_encode($typingData));
        } else {
            \Log::info("getTypingIndicators: no typing indicator found");
        }

        return response()->json([
            'success' => true,
            'data' => $indicators
        ]);
    }

    public function updatePrivacySettings(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'contact_id' => 'required|exists:users,id',
            'settings' => 'required|array',
            'settings.grant_online_status' => 'boolean',
            'settings.grant_read_receipts' => 'boolean',
            'settings.grant_delivery_receipts' => 'boolean',
            'settings.grant_private_images' => 'boolean',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation errors',
                'errors' => $validator->errors()
            ], 422);
        }

        $currentUserId = $request->user()->id;
        $contactId = $request->contact_id;
        $settings = $request->settings;

        // Check if user is blocked
        $isBlocked = \App\Models\UserBlock::where('user_id', $currentUserId)
            ->where('blocked_user_id', $contactId)
            ->exists();
        
        $isBlockedBy = \App\Models\UserBlock::where('user_id', $contactId)
            ->where('blocked_user_id', $currentUserId)
            ->exists();
        
        if ($isBlocked || $isBlockedBy) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot update privacy settings for blocked user'
            ], 403);
        }

        // Update or create privacy settings in database
        \App\Models\UserPrivacySettings::updateOrCreate(
            [
                'user_id' => $currentUserId,
                'contact_id' => $contactId,
            ],
            [
                'grant_online_status' => $settings['grant_online_status'] ?? true,
                'grant_read_receipts' => $settings['grant_read_receipts'] ?? false,
                'grant_delivery_receipts' => $settings['grant_delivery_receipts'] ?? false,
                'grant_private_images' => $settings['grant_private_images'] ?? false,
            ]
        );

        // Also update the reverse relationship - what the contact receives from current user
        \App\Models\UserPrivacySettings::updateOrCreate(
            [
                'user_id' => $contactId,
                'contact_id' => $currentUserId,
            ],
            [
                'receive_online_status' => $settings['grant_online_status'] ?? true,
                'receive_read_receipts' => $settings['grant_read_receipts'] ?? false,
                'receive_delivery_receipts' => $settings['grant_delivery_receipts'] ?? false,
                'receive_private_images' => $settings['grant_private_images'] ?? false,
            ]
        );

        // Store privacy settings update in cache with 30 seconds expiration
        $cacheKey = "privacy_settings_update_{$currentUserId}_{$contactId}";
        
        \Log::info("updatePrivacySettings: currentUserId=$currentUserId, contactId=$contactId, settings=" . json_encode($settings) . ", cacheKey=$cacheKey");
        
        $privacyData = [
            'user_id' => $currentUserId,
            'contact_id' => $contactId,
            'privacy_settings' => $settings,
            'timestamp' => now()->toISOString(),
        ];
        
        \Cache::put($cacheKey, $privacyData, 30); // 30 seconds
        \Log::info("updatePrivacySettings: stored privacy data in cache: " . json_encode($privacyData));

        return response()->json([
            'success' => true,
            'message' => 'Privacy settings updated successfully'
        ]);
    }

    public function getPrivacySettingsUpdates(Request $request, $contactId)
    {
        $currentUserId = $request->user()->id;

        // Check if user is blocked
        $isBlocked = \App\Models\UserBlock::where('user_id', $currentUserId)
            ->where('blocked_user_id', $contactId)
            ->exists();
        
        $isBlockedBy = \App\Models\UserBlock::where('user_id', $contactId)
            ->where('blocked_user_id', $currentUserId)
            ->exists();
        
        if ($isBlocked || $isBlockedBy) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot access privacy settings updates for blocked user'
            ], 403);
        }

        // Get privacy settings update from cache
        // The cache key should be: privacy_settings_update_{senderId}_{recipientId}
        // So we need: privacy_settings_update_{$contactId}_{$currentUserId}
        $cacheKey = "privacy_settings_update_{$contactId}_{$currentUserId}";
        $privacyData = \Cache::get($cacheKey);

        \Log::info("getPrivacySettingsUpdates: currentUserId=$currentUserId, contactId=$contactId, cacheKey=$cacheKey");
        \Log::info("getPrivacySettingsUpdates: privacyData from cache: " . json_encode($privacyData));

        $updates = [];
        if ($privacyData) {
            $updates[] = $privacyData;
            \Log::info("getPrivacySettingsUpdates: found privacy settings update: " . json_encode($privacyData));
        } else {
            \Log::info("getPrivacySettingsUpdates: no privacy settings update found");
        }

        return response()->json([
            'success' => true,
            'data' => $updates
        ]);
    }

    /**
     * Block user
     */
    public function blockUser(Request $request, $userId)
    {
        $currentUserId = $request->user()->id;
        
        \Log::info("blockUser called: currentUserId=$currentUserId, targetUserId=$userId");
        
        // Don't allow blocking yourself
        if ($currentUserId == $userId) {
            return response()->json([
                'success' => false,
                'message' => 'Cannot block yourself'
            ], 400);
        }

        // Check if user is already blocked
        $existingBlock = \App\Models\UserBlock::where('user_id', $currentUserId)
            ->where('blocked_user_id', $userId)
            ->first();

        if ($existingBlock) {
            return response()->json([
                'success' => false,
                'message' => 'User is already blocked'
            ], 400);
        }

        // Create block record
        \App\Models\UserBlock::create([
            'user_id' => $currentUserId,
            'blocked_user_id' => $userId,
        ]);

        \Log::info("User $userId blocked by user $currentUserId");

        return response()->json([
            'success' => true,
            'message' => 'User blocked successfully'
        ]);
    }

    /**
     * Unblock user
     */
    public function unblockUser(Request $request, $userId)
    {
        $currentUserId = $request->user()->id;
        
        \Log::info("unblockUser called: currentUserId=$currentUserId, targetUserId=$userId");

        // Remove block record
        $deleted = \App\Models\UserBlock::where('user_id', $currentUserId)
            ->where('blocked_user_id', $userId)
            ->delete();

        if ($deleted > 0) {
            \Log::info("User $userId unblocked by user $currentUserId");
            return response()->json([
                'success' => true,
                'message' => 'User unblocked successfully'
            ]);
        } else {
            return response()->json([
                'success' => false,
                'message' => 'User is not blocked'
            ], 400);
        }
    }

    /**
     * Get message status for a conversation
     */
    public function getMessageStatus(Request $request, $contactId)
    {
        $currentUserId = $request->user()->id;

        // Get privacy settings - what the contact grants to the current user
        $privacySettings = UserPrivacySettings::where('user_id', $contactId)
            ->where('contact_id', $currentUserId)
            ->first();

        if (!$privacySettings) {
            // Create default settings for what the contact grants to current user
            $privacySettings = UserPrivacySettings::create([
                'user_id' => $contactId,
                'contact_id' => $currentUserId,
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

        // Map grant_* to receive_* for the frontend
        $mappedSettings = [
            'user_id' => $privacySettings->user_id,
            'contact_id' => $privacySettings->contact_id,
            'grant_online_status' => $privacySettings->grant_online_status,
            'grant_read_receipts' => $privacySettings->grant_read_receipts,
            'grant_delivery_receipts' => $privacySettings->grant_delivery_receipts,
            'grant_private_images' => $privacySettings->grant_private_images,
            'receive_online_status' => $privacySettings->grant_online_status, // Map grant_* to receive_*
            'receive_read_receipts' => $privacySettings->grant_read_receipts, // Map grant_* to receive_*
            'receive_delivery_receipts' => $privacySettings->grant_delivery_receipts, // Map grant_* to receive_*
            'receive_private_images' => $privacySettings->grant_private_images, // Map grant_* to receive_*
            'created_at' => $privacySettings->created_at,
            'updated_at' => $privacySettings->updated_at,
        ];

        // Get unread message count
        $unreadCount = Message::where('receiver_id', $currentUserId)
            ->where('sender_id', $contactId)
            ->where('status', '!=', 'read')
            ->count();

        // Get last message
        $lastMessage = Message::where(function($query) use ($currentUserId, $contactId) {
                $query->where('sender_id', $currentUserId)
                      ->where('receiver_id', $contactId);
            })
            ->orWhere(function($query) use ($currentUserId, $contactId) {
                $query->where('sender_id', $contactId)
                      ->where('receiver_id', $currentUserId);
            })
            ->orderBy('created_at', 'desc')
            ->first();

        return response()->json([
            'success' => true,
            'data' => [
                'privacy_settings' => $mappedSettings,
                'unread_count' => $unreadCount,
                'last_message' => $lastMessage,
            ]
        ]);
    }

    /**
     * Ensure privacy settings exist for a user-contact pair
     */
    private function ensurePrivacySettingsExist($userId, $contactId)
    {
        // Only create if doesn't exist, don't update existing settings
        UserPrivacySettings::firstOrCreate(
            ['user_id' => $userId, 'contact_id' => $contactId],
            [
                'grant_online_status' => true,
                'grant_read_receipts' => true,
                'grant_delivery_receipts' => true,
                'receive_online_status' => true,
                'receive_read_receipts' => true,
                'receive_delivery_receipts' => true,
            ]
        );
    }
}

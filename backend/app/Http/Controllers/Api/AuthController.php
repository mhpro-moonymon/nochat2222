<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    /**
     * Generate random username
     */
    private function generateRandomUsername($length = 8)
    {
        $characters = 'abcdefghijklmnopqrstuvwxyz0123456789';
        $username = '';
        
        for ($i = 0; $i < $length; $i++) {
            $username .= $characters[rand(0, strlen($characters) - 1)];
        }
        
        // Check if username already exists, if so, add numbers
        $originalUsername = $username;
        $counter = 1;
        while (User::where('username', $username)->exists()) {
            $username = $originalUsername . $counter;
            $counter++;
        }
        
        return $username;
    }

    /**
     * Register a new user
     */
    public function register(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users',
            'password' => 'required|string|min:8',
            'username' => 'nullable|string|max:50|unique:users',
            'gender' => 'nullable|string|in:male,female',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation errors',
                'errors' => $validator->errors()
            ], 422);
        }

        $user = User::create([
            'name' => $request->name,
            'email' => $request->email,
            'password' => Hash::make($request->password),
            'username' => $request->username,
            'gender' => $request->gender,
        ]);

        $token = $user->createToken('auth_token')->plainTextToken;

        return response()->json([
            'success' => true,
            'message' => 'User registered successfully',
            'data' => [
                'user' => $user,
                'token' => $token,
            ]
        ], 201);
    }

    /**
     * Login user
     */
    public function login(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email',
            'password' => 'required',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation errors',
                'errors' => $validator->errors()
            ], 422);
        }

        if (!Auth::attempt($request->only('email', 'password'))) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid credentials'
            ], 401);
        }

        $user = User::where('email', $request->email)->firstOrFail();
        $token = $user->createToken('auth_token')->plainTextToken;

        // Update user online status
        $user->update([
            'is_online' => true,
            'last_seen' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Login successful',
            'data' => [
                'user' => $user,
                'token' => $token,
            ]
        ]);
    }

    /**
     * Logout user
     */
    public function logout(Request $request)
    {
        $user = $request->user();
        
        // Update user offline status
        $user->update([
            'is_online' => false,
            'last_seen' => now(),
        ]);

        $request->user()->currentAccessToken()->delete();

        return response()->json([
            'success' => true,
            'message' => 'Logout successful'
        ]);
    }

    /**
     * Create anonymous user (login without account)
     */
    public function createAnonymousUser()
    {
        $randomUsername = $this->generateRandomUsername();
        
        $user = User::create([
            'name' => 'مستخدم مجهول',
            'email' => 'anonymous_' . uniqid() . '@temp.com',
            'password' => Hash::make(uniqid()),
            'username' => $randomUsername,
        ]);

        $token = $user->createToken('auth_token')->plainTextToken;

        // Update user online status
        $user->update([
            'is_online' => true,
            'last_seen' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'تم إنشاء مستخدم مجهول بنجاح',
            'data' => [
                'user' => $user,
                'token' => $token,
            ]
        ], 201);
    }

    /**
     * Convert anonymous user to regular account
     */
    public function convertToRegularAccount(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users,email,' . $request->user()->id,
            'password' => 'required|string|min:8',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation errors',
                'errors' => $validator->errors()
            ], 422);
        }

        $user = $request->user();
        
        // Check if user is anonymous
        if (!str_starts_with($user->email, 'anonymous_')) {
            return response()->json([
                'success' => false,
                'message' => 'User is already a regular account'
            ], 400);
        }

        $user->update([
            'name' => $request->name,
            'email' => $request->email,
            'password' => Hash::make($request->password),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Account converted successfully',
            'data' => $user
        ]);
    }

    /**
     * Get current user
     */
    public function me(Request $request)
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

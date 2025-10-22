<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Product;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Validator;

class ProductController extends Controller
{
    /**
     * Display a listing of the resource.
     */
    public function index(): JsonResponse
    {
        try {
            // التحقق من أن المستخدم مسجل دخوله
            if (!Auth::check()) {
                return response()->json([
                    'success' => false,
                    'message' => 'يجب تسجيل الدخول أولاً'
                ], 401);
            }

            $products = Product::with('user')->where('user_id', Auth::id())->get();
            
            return response()->json([
                'success' => true,
                'data' => $products
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'خطأ في جلب المنتجات: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Store a newly created resource in storage.
     */
    public function store(Request $request): JsonResponse
    {
        try {
            // التحقق من أن المستخدم مسجل دخوله
            if (!Auth::check()) {
                return response()->json([
                    'success' => false,
                    'message' => 'يجب تسجيل الدخول أولاً'
                ], 401);
            }

            $validator = Validator::make($request->all(), [
                'name' => 'required|string|max:255',
                'description' => 'required|string',
                'image_url' => 'nullable|string|max:500',
                'original_price' => 'required|numeric|min:0',
                'discounted_price' => 'nullable|numeric|min:0',
                'type' => 'required|in:post,product,service,offer',
            ]);

            if ($validator->fails()) {
                return response()->json([
                    'success' => false,
                    'message' => 'بيانات غير صحيحة',
                    'errors' => $validator->errors()
                ], 422);
            }

            $product = Product::create([
                'name' => $request->name,
                'description' => $request->description,
                'image_url' => $request->image_url,
                'original_price' => $request->original_price,
                'discounted_price' => $request->discounted_price,
                'type' => $request->type,
                'user_id' => Auth::id(),
            ]);

            return response()->json([
                'success' => true,
                'message' => 'تم إنشاء المنتج بنجاح',
                'data' => $product->load('user')
            ], 201);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'خطأ في إنشاء المنتج: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Display the specified resource.
     */
    public function show(string $id): JsonResponse
    {
        try {
            $product = Product::with('user')->findOrFail($id);
            
            return response()->json([
                'success' => true,
                'data' => $product
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'المنتج غير موجود'
            ], 404);
        }
    }

    /**
     * Update the specified resource in storage.
     */
    public function update(Request $request, string $id): JsonResponse
    {
        try {
            $product = Product::findOrFail($id);
            
            // التحقق من أن المستخدم يملك المنتج
            if ($product->user_id !== Auth::id()) {
                return response()->json([
                    'success' => false,
                    'message' => 'غير مصرح لك بتعديل هذا المنتج'
                ], 403);
            }

            $validator = Validator::make($request->all(), [
                'name' => 'required|string|max:255',
                'description' => 'required|string',
                'image_url' => 'nullable|string|max:500',
                'original_price' => 'required|numeric|min:0',
                'discounted_price' => 'nullable|numeric|min:0',
                'type' => 'required|in:post,product,service,offer',
            ]);

            if ($validator->fails()) {
                return response()->json([
                    'success' => false,
                    'message' => 'بيانات غير صحيحة',
                    'errors' => $validator->errors()
                ], 422);
            }

            $product->update([
                'name' => $request->name,
                'description' => $request->description,
                'image_url' => $request->image_url,
                'original_price' => $request->original_price,
                'discounted_price' => $request->discounted_price,
                'type' => $request->type,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'تم تحديث المنتج بنجاح',
                'data' => $product->load('user')
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'خطأ في تحديث المنتج: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Remove the specified resource from storage.
     */
    public function destroy(string $id): JsonResponse
    {
        try {
            $product = Product::findOrFail($id);
            
            // التحقق من أن المستخدم يملك المنتج
            if ($product->user_id !== Auth::id()) {
                return response()->json([
                    'success' => false,
                    'message' => 'غير مصرح لك بحذف هذا المنتج'
                ], 403);
            }

            $product->delete();

            return response()->json([
                'success' => true,
                'message' => 'تم حذف المنتج بنجاح'
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'خطأ في حذف المنتج: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get products by user
     */
    public function getUserProducts(string $userId): JsonResponse
    {
        try {
            // التحقق من أن المستخدم مسجل دخوله
            if (!Auth::check()) {
                return response()->json([
                    'success' => false,
                    'message' => 'يجب تسجيل الدخول أولاً'
                ], 401);
            }

            $products = Product::where('user_id', $userId)->with('user')->get();
            
            return response()->json([
                'success' => true,
                'data' => $products
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'خطأ في جلب منتجات المستخدم: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get products by type for a specific user (read-only)
     */
    public function getUserProductsByType(string $userId, string $type): JsonResponse
    {
        try {
            // التحقق من أن المستخدم مسجل دخوله
            if (!Auth::check()) {
                return response()->json([
                    'success' => false,
                    'message' => 'يجب تسجيل الدخول أولاً'
                ], 401);
            }

            $products = Product::where('user_id', $userId)
                ->where('type', $type)
                ->with('user')
                ->get();
            
            return response()->json([
                'success' => true,
                'data' => $products
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'خطأ في جلب منتجات المستخدم: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get products by type
     */
    public function getProductsByType(string $type): JsonResponse
    {
        try {
            // التحقق من أن المستخدم مسجل دخوله
            if (!Auth::check()) {
                return response()->json([
                    'success' => false,
                    'message' => 'يجب تسجيل الدخول أولاً'
                ], 401);
            }

            $products = Product::where('type', $type)
                ->where('user_id', Auth::id())
                ->with('user')
                ->get();
            
            return response()->json([
                'success' => true,
                'data' => $products
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'خطأ في جلب المنتجات: ' . $e->getMessage()
            ], 500);
        }
    }
}

<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;

class AdminController extends Controller
{
    public function index()
    {
        $users = User::orderBy('created_at', 'desc')->get();
        return view('admin.index', compact('users'));
    }

    public function edit(User $user)
    {
        return view('admin.edit', compact('user'));
    }

    public function update(Request $request, User $user)
    {
        // Validate the request
        $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|max:255|unique:users,email,' . $user->id,
            'nickname' => 'nullable|string|max:255',
            'age' => 'nullable|integer|min:1|max:120',
            'height' => 'nullable|numeric|min:50|max:300',
            'weight' => 'nullable|numeric|min:20|max:500',
            'bio' => 'nullable|string|max:1000',
            'phone' => 'nullable|string|max:20',
        ]);

        // Update the user
        $user->name = $request->name;
        $user->email = $request->email;
        $user->nickname = $request->nickname;
        $user->age = $request->age;
        $user->height = $request->height;
        $user->weight = $request->weight;
        $user->bio = $request->bio;
        $user->phone = $request->phone;
        $user->save();

        return redirect('/admin')->with('success', 'تم تحديث المستخدم بنجاح');
    }

    public function delete(User $user)
    {
        $user->delete();
        return redirect('/admin')->with('success', 'تم حذف المستخدم بنجاح');
    }
}

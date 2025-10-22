<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class UpdateLastSeen
{
    /**
     * Handle an incoming request.
     *
     * @param  \Closure(\Illuminate\Http\Request): (\Symfony\Component\HttpFoundation\Response)  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        // Update last_seen for authenticated users
        if ($request->user()) {
            $user = $request->user();
            
            // Only update if last_seen is older than 30 seconds to avoid too frequent updates
            $shouldUpdate = !$user->last_seen || 
                           $user->last_seen->diffInSeconds(now()) >= 30;
            
            if ($shouldUpdate) {
                $user->update([
                    'last_seen' => now(),
                    'is_online' => true, // Mark as online when making API calls
                ]);
            }
        }

        return $next($request);
    }
}

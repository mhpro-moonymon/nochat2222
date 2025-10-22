<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class UserPrivacySettings extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'contact_id',
        'grant_online_status',
        'grant_read_receipts',
        'grant_delivery_receipts',
        'grant_private_images',
        'receive_online_status',
        'receive_read_receipts',
        'receive_delivery_receipts',
        'receive_private_images',
    ];

    protected $casts = [
        'grant_online_status' => 'boolean',
        'grant_read_receipts' => 'boolean',
        'grant_delivery_receipts' => 'boolean',
        'grant_private_images' => 'boolean',
        'receive_online_status' => 'boolean',
        'receive_read_receipts' => 'boolean',
        'receive_delivery_receipts' => 'boolean',
        'receive_private_images' => 'boolean',
    ];

    public function user()
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function contact()
    {
        return $this->belongsTo(User::class, 'contact_id');
    }
}
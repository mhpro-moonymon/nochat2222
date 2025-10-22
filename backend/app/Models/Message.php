<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;

class Message extends Model
{
    use HasFactory;

    protected $fillable = [
        'sender_id',
        'receiver_id',
        'message',
        'status',
        'is_edited',
        'is_deleted_for_sender',
        'is_deleted_for_receiver',
        'is_deleted_for_everyone',
        'original_message',
        'edited_at',
    ];

    protected function casts(): array
    {
        return [
            'created_at' => 'datetime',
            'updated_at' => 'datetime',
            'edited_at' => 'datetime',
            'is_edited' => 'boolean',
            'is_deleted_for_sender' => 'boolean',
            'is_deleted_for_receiver' => 'boolean',
            'is_deleted_for_everyone' => 'boolean',
        ];
    }

    /**
     * Get the user who sent the message.
     */
    public function sender()
    {
        return $this->belongsTo(User::class, 'sender_id');
    }

    /**
     * Get the user who received the message.
     */
    public function receiver()
    {
        return $this->belongsTo(User::class, 'receiver_id');
    }
}

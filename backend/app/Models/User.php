<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    /** @use HasFactory<\Database\Factories\UserFactory> */
    use HasFactory, Notifiable, HasApiTokens;

    /**
     * The attributes that are mass assignable.
     *
     * @var list<string>
     */
    protected $fillable = [
        'name',
        'email',
        'password',
        'email_verified',
        'pinned_until',
        'gender',
        'username',
        'nickname',
        'age',
        'height',
        'weight',
        'bio',
        'phone',
        'latitude',
        'longitude',
        'location_name',
        'is_online',
        'last_seen',
        'last_location_update',
        'profile_image',
        'private_image_1',
        'private_image_2',
        'private_image_3',
        'private_image_4',
        'front_id_image',
        'back_id_image',
        'is_verified',
        'verification_status',
    ];

    /**
     * The attributes that should be hidden for serialization.
     *
     * @var list<string>
     */
    protected $hidden = [
        'password',
        'remember_token',
    ];

    /**
     * The attributes that should be appended to the model's array form.
     *
     * @var list<string>
     */
    protected $appends = [
        'profile_image_base64',
        'private_image_1_base64',
        'private_image_2_base64',
        'private_image_3_base64',
        'private_image_4_base64',
    ];


    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'email_verified' => 'boolean',
            'pinned_until' => 'datetime',
            'is_online' => 'boolean',
            'last_seen' => 'datetime',
            'last_location_update' => 'datetime',
            'height' => 'decimal:2',
            'weight' => 'decimal:2',
            'latitude' => 'decimal:8',
            'longitude' => 'decimal:8',
            'is_verified' => 'boolean',
        ];
    }

    /**
     * Get the messages sent by this user.
     */
    public function sentMessages()
    {
        return $this->hasMany(Message::class, 'sender_id');
    }

    /**
     * Get the messages received by this user.
     */
    public function receivedMessages()
    {
        return $this->hasMany(Message::class, 'receiver_id');
    }

    /**
     * Get profile image as base64
     */
    public function getProfileImageBase64Attribute()
    {
        if ($this->profile_image) {
            return $this->getImageBase64($this->profile_image);
        }
        return null;
    }

    /**
     * Get private image 1 as base64
     */
    public function getPrivateImage1Base64Attribute()
    {
        if ($this->private_image_1) {
            return $this->getImageBase64($this->private_image_1);
        }
        return null;
    }

    /**
     * Get private image 2 as base64
     */
    public function getPrivateImage2Base64Attribute()
    {
        if ($this->private_image_2) {
            return $this->getImageBase64($this->private_image_2);
        }
        return null;
    }

    /**
     * Get private image 3 as base64
     */
    public function getPrivateImage3Base64Attribute()
    {
        if ($this->private_image_3) {
            return $this->getImageBase64($this->private_image_3);
        }
        return null;
    }

    /**
     * Get private image 4 as base64
     */
    public function getPrivateImage4Base64Attribute()
    {
        if ($this->private_image_4) {
            return $this->getImageBase64($this->private_image_4);
        }
        return null;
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

    /**
     * Convert the model instance to an array.
     *
     * @return array
     */
    public function toArray()
    {
        $array = parent::toArray();
        
        // Remove original image URLs and keep only base64
        unset($array['profile_image']);
        unset($array['private_image_1']);
        unset($array['private_image_2']);
        unset($array['private_image_3']);
        unset($array['private_image_4']);
        
        return $array;
    }
}

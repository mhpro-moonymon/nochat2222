<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('users', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('email')->unique();
            $table->timestamp('email_verified_at')->nullable();
            $table->string('password');
            $table->rememberToken();
            
            // Additional profile fields
            $table->string('gender')->nullable()->after('email');
            $table->string('username')->unique()->nullable()->after('gender');
            $table->boolean('email_verified')->default(false)->after('email');
            $table->timestamp('pinned_until')->default('2025-12-12 23:59:59')->after('email_verified');
            
            // Location fields
            $table->decimal('latitude', 10, 8)->nullable();
            $table->decimal('longitude', 11, 8)->nullable();
            $table->string('location_name')->nullable();
            $table->timestamp('last_location_update')->nullable();
            
            // Profile details
            $table->string('nickname')->nullable();
            $table->integer('age')->nullable();
            $table->decimal('height', 5, 2)->nullable(); // in cm
            $table->decimal('weight', 5, 2)->nullable(); // in kg
            $table->text('bio')->nullable();
            $table->string('phone')->nullable();
            $table->boolean('is_online')->default(false);
            $table->timestamp('last_seen')->nullable();
            
            // Images
            $table->string('profile_image')->nullable();
            $table->string('private_image_1')->nullable();
            $table->string('private_image_2')->nullable();
            $table->string('private_image_3')->nullable();
            $table->string('private_image_4')->nullable();
            
            // Verification fields
            $table->string('front_id_image')->nullable();
            $table->string('back_id_image')->nullable();
            $table->boolean('is_verified')->default(false);
            $table->string('verification_status')->default('pending'); // pending, approved, rejected
            
            $table->timestamps();
        });

        Schema::create('password_reset_tokens', function (Blueprint $table) {
            $table->string('email')->primary();
            $table->string('token');
            $table->timestamp('created_at')->nullable();
        });

        Schema::create('sessions', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->foreignId('user_id')->nullable()->index();
            $table->string('ip_address', 45)->nullable();
            $table->text('user_agent')->nullable();
            $table->longText('payload');
            $table->integer('last_activity')->index();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('users');
        Schema::dropIfExists('password_reset_tokens');
        Schema::dropIfExists('sessions');
    }
};

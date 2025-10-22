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
        Schema::table('user_privacy_settings', function (Blueprint $table) {
            $table->boolean('grant_private_images')->default(true)->after('grant_delivery_receipts');
            $table->boolean('receive_private_images')->default(true)->after('receive_delivery_receipts');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('user_privacy_settings', function (Blueprint $table) {
            $table->dropColumn(['grant_private_images', 'receive_private_images']);
        });
    }
};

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
        Schema::table('messages', function (Blueprint $table) {
            $table->boolean('is_edited')->default(false)->after('status');
            $table->boolean('is_deleted_for_sender')->default(false)->after('is_edited');
            $table->boolean('is_deleted_for_receiver')->default(false)->after('is_deleted_for_sender');
            $table->boolean('is_deleted_for_everyone')->default(false)->after('is_deleted_for_receiver');
            $table->text('original_message')->nullable()->after('is_deleted_for_everyone');
            $table->timestamp('edited_at')->nullable()->after('original_message');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('messages', function (Blueprint $table) {
            $table->dropColumn([
                'is_edited',
                'is_deleted_for_sender',
                'is_deleted_for_receiver',
                'is_deleted_for_everyone',
                'original_message',
                'edited_at'
            ]);
        });
    }
};

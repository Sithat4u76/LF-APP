<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $t) {
            $t->string('student_id')->nullable()->unique();
            $t->string('role')->default('user');
            $t->string('locale', 2)->default('en');
        });
        Schema::create('items', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('name', 150);
            $t->string('type', 10);
            $t->string('category', 30);
            $t->string('location', 50);
            $t->date('event_date');
            $t->text('description');
            $t->string('review_status')->default('pending');
            $t->string('item_status')->default('available');
            $t->text('review_message')->nullable();
            $t->timestamps();
            $t->index(['review_status', 'type', 'category']);
        });
        Schema::create('item_images', function (Blueprint $t) {
            $t->id();
            $t->foreignId('item_id')->constrained()->cascadeOnDelete();
            $t->string('path');
            $t->timestamps();
        });
        Schema::create('claims', function (Blueprint $t) {
            $t->id();
            $t->foreignId('item_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->text('explanation');
            $t->text('additional_details')->nullable();
            $t->string('status')->default('pending');
            $t->text('review_message')->nullable();
            $t->timestamps();
        });
        Schema::create('claim_evidence', function (Blueprint $t) {
            $t->id();
            $t->foreignId('claim_id')->constrained()->cascadeOnDelete();
            $t->string('path');
            $t->timestamps();
        });
        Schema::create('user_notifications', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('type');
            $t->string('message');
            $t->timestamp('read_at')->nullable();
            $t->timestamps();
        });
        Schema::create('post_flags', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('item_id')->constrained()->cascadeOnDelete();
            $t->string('reason', 500);
            $t->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('post_flags');
        Schema::dropIfExists('user_notifications');
        Schema::dropIfExists('claim_evidence');
        Schema::dropIfExists('claims');
        Schema::dropIfExists('item_images');
        Schema::dropIfExists('items');
        Schema::table('users', function (Blueprint $t) {
            $t->dropUnique(['student_id']);
            $t->dropColumn(['student_id', 'role', 'locale']);
        });
    }
};

<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

return new class extends Migration
{
    private array $categories = ['electronics', 'documents', 'bags', 'accessories', 'keys', 'books', 'other'];

    private array $locations = ['library', 'lab', 'mainBuilding', 'cafeteria', 'parking', 'classroom'];

    public function up(): void
    {
        Schema::create('categories', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 50)->unique();
            $table->string('name', 100);
            $table->timestamps();
        });

        Schema::create('locations', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 50)->unique();
            $table->string('name', 100);
            $table->timestamps();
        });

        $this->seedLookup('categories', 'category', $this->categories);
        $this->seedLookup('locations', 'location', $this->locations);

        Schema::table('items', function (Blueprint $table) {
            $table->unsignedBigInteger('category_id')->nullable();
            $table->unsignedBigInteger('location_id')->nullable();
            $table->foreign('category_id')->references('id')->on('categories')->restrictOnDelete();
            $table->foreign('location_id')->references('id')->on('locations')->restrictOnDelete();
            $table->index(['category_id', 'location_id']);
            $table->foreignId('approved_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('reviewed_at')->nullable();
        });

        foreach (DB::table('items')->get(['id', 'category', 'location']) as $item) {
            DB::table('items')->where('id', $item->id)->update([
                'category_id' => DB::table('categories')->where('slug', $item->category)->value('id'),
                'location_id' => DB::table('locations')->where('slug', $item->location)->value('id'),
            ]);
        }

        Schema::table('items', function (Blueprint $table) {
            $table->unsignedBigInteger('category_id')->nullable(false)->change();
            $table->unsignedBigInteger('location_id')->nullable(false)->change();
        });

        Schema::table('claims', function (Blueprint $table) {
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('reviewed_at')->nullable();
        });

        Schema::table('post_flags', function (Blueprint $table) {
            $table->string('status', 30)->default('pending');
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->index(['status', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::table('post_flags', function (Blueprint $table) {
            $table->dropIndex(['status', 'created_at']);
            $table->dropConstrainedForeignId('reviewed_by');
            $table->dropColumn(['status', 'reviewed_at']);
        });

        Schema::table('claims', function (Blueprint $table) {
            $table->dropConstrainedForeignId('reviewed_by');
            $table->dropColumn('reviewed_at');
        });

        Schema::table('items', function (Blueprint $table) {
            $table->dropForeign(['category_id']);
            $table->dropForeign(['location_id']);
            $table->dropIndex(['category_id', 'location_id']);
            $table->dropConstrainedForeignId('approved_by');
            $table->dropColumn(['category_id', 'location_id', 'reviewed_at']);
        });

        Schema::dropIfExists('locations');
        Schema::dropIfExists('categories');
    }

    private function seedLookup(string $table, string $itemColumn, array $canonical): void
    {
        $values = array_unique(array_merge(
            $canonical,
            DB::table('items')->distinct()->pluck($itemColumn)->filter()->all(),
        ));
        $now = now();

        foreach ($values as $slug) {
            DB::table($table)->insertOrIgnore([
                'slug' => $slug,
                'name' => Str::headline($slug),
                'created_at' => $now,
                'updated_at' => $now,
            ]);
        }
    }
};

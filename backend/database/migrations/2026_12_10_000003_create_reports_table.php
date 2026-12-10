<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('reports', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('facility_id')->constrained('facilities')->cascadeOnDelete();
            $table->string('photo_path', 255)->nullable();
            $table->text('description');
            $table->enum('priority', ['low', 'medium', 'high'])->default('medium');
            $table->enum('status', ['pending', 'verified', 'in_progress', 'done', 'confirmed', 'reopened'])
                ->default('pending')
                ->index();
            $table->string('technician_name', 100)->nullable();
            $table->text('reopen_note')->nullable();
            $table->dateTime('sla_deadline')->nullable();
            $table->dateTime('sla_stopped_at')->nullable();
            $table->boolean('sla_breached')->default(false);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('reports');
    }
};

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Report extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'facility_id',
        'photo_path',
        'description',
        'priority',
        'status',
        'technician_name',
        'reopen_note',
        'sla_deadline',
        'sla_stopped_at',
        'sla_breached',
    ];

    protected function casts(): array
    {
        return [
            'sla_deadline' => 'datetime',
            'sla_stopped_at' => 'datetime',
            'sla_breached' => 'boolean',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function facility(): BelongsTo
    {
        return $this->belongsTo(Facility::class);
    }

    public function logs(): HasMany
    {
        return $this->hasMany(ReportLog::class)
            ->orderBy('created_at', 'asc')
            ->orderBy('id', 'asc');
    }
}

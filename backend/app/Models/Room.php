<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Room extends Model
{
    use HasFactory;

    protected $fillable = [
        'floor',
        'room_number',
        'name',
        'qr_code',
    ];

    public function facilities(): HasMany
    {
        return $this->hasMany(Facility::class);
    }
}

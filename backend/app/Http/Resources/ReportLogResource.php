<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin \App\Models\ReportLog
 */
class ReportLogResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'status' => $this->status,
            'note' => $this->note,
            'changed_by' => $this->whenLoaded('changer', fn () => $this->changer ? [
                'id' => $this->changer->id,
                'name' => $this->changer->name,
                'role' => $this->changer->role,
            ] : null),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}

<?php

namespace App\Http\Resources;

use App\Services\SlaService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin \App\Models\Report
 */
class ReportResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $sla = app(SlaService::class)->evaluateReport($this->resource);

        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'facility_id' => $this->facility_id,
            'photo_path' => $this->photo_path,
            'description' => $this->description,
            'priority' => $this->priority,
            'status' => $this->status,
            'technician_name' => $this->technician_name,
            'reopen_note' => $this->reopen_note,
            'sla_deadline' => $this->sla_deadline?->toIso8601String(),
            'sla_stopped_at' => $this->sla_stopped_at?->toIso8601String(),
            'sla_breached' => $sla['sla_breached'],
            'sla_remaining_seconds' => $sla['sla_remaining_seconds'],
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
            'user' => $this->whenLoaded('user', fn () => $this->user ? [
                'id' => $this->user->id,
                'name' => $this->user->name,
                'username' => $this->user->username,
            ] : null),
            'facility' => $this->whenLoaded('facility', fn () => $this->facility ? [
                'id' => $this->facility->id,
                'name' => $this->facility->name,
                'category' => $this->facility->category,
                'qr_code' => $this->facility->qr_code,
                'room' => $this->facility->relationLoaded('room') && $this->facility->room ? [
                    'id' => $this->facility->room->id,
                    'floor' => $this->facility->room->floor,
                    'room_number' => $this->facility->room->room_number,
                    'name' => $this->facility->room->name,
                ] : null,
            ] : null),
            'logs' => ReportLogResource::collection($this->whenLoaded('logs')),
        ];
    }
}

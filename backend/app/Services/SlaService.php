<?php

namespace App\Services;

use App\Models\Report;
use Illuminate\Support\Carbon;

class SlaService
{
    public const ACTIVE_STATUSES = ['pending', 'verified', 'in_progress', 'reopened'];
    public const STOPPED_STATUSES = ['done', 'confirmed'];

    public function calculateDeadline(string $priority, ?Carbon $from = null): Carbon
    {
        $base = ($from ?? now())->copy();

        return match ($priority) {
            'high' => $base->addHours(24),
            'low' => $base->addHours(72),
            default => $base->addHours(48),
        };
    }

    public function syncBreachedActiveReports(): void
    {
        Report::query()
            ->whereIn('status', self::ACTIVE_STATUSES)
            ->whereNull('sla_stopped_at')
            ->where('sla_breached', false)
            ->whereNotNull('sla_deadline')
            ->where('sla_deadline', '<', now())
            ->update(['sla_breached' => true]);
    }

    /**
     * @return array{sla_breached: bool, sla_remaining_seconds: int}
     */
    public function evaluateReport(Report $report): array
    {
        if (in_array($report->status, self::STOPPED_STATUSES, true) || $report->sla_stopped_at !== null) {
            return [
                'sla_breached' => (bool) $report->sla_breached,
                'sla_remaining_seconds' => 0,
            ];
        }

        if ($report->sla_deadline === null) {
            return [
                'sla_breached' => (bool) $report->sla_breached,
                'sla_remaining_seconds' => 0,
            ];
        }

        $now = now();

        if ($now->gt($report->sla_deadline)) {
            if (! $report->sla_breached) {
                $report->forceFill(['sla_breached' => true])->save();
            }

            return [
                'sla_breached' => true,
                'sla_remaining_seconds' => 0,
            ];
        }

        return [
            'sla_breached' => (bool) $report->sla_breached,
            'sla_remaining_seconds' => max(0, (int) $now->diffInSeconds($report->sla_deadline, false)),
        ];
    }
}

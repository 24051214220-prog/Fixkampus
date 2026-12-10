<?php

namespace App\Services;

use App\Models\Facility;
use App\Models\Report;
use App\Models\ReportLog;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ReportWorkflowService
{
    public function __construct(private readonly SlaService $slaService)
    {
    }

    public function createReport(User $actor, Facility $facility, array $data, string $photoPath): Report
    {
        return DB::transaction(function () use ($actor, $facility, $data, $photoPath): Report {
            $now = now();
            $deadline = $this->slaService->calculateDeadline($data['priority'], $now);

            $report = Report::create([
                'user_id' => $actor->id,
                'facility_id' => $facility->id,
                'photo_path' => $photoPath,
                'description' => $data['description'],
                'priority' => $data['priority'],
                'status' => 'pending',
                'sla_deadline' => $deadline,
                'sla_stopped_at' => null,
                'sla_breached' => false,
            ]);

            $this->recordLog($report, 'pending', 'Laporan dibuat oleh pelapor', $actor->id, $now);

            return $report->load(['user', 'facility.room', 'logs.changer']);
        });
    }

    public function verify(Report $report, User $admin): Report
    {
        $this->assertValidStatus($report, ['pending'], 'Laporan hanya dapat diverifikasi dari status pending.');

        return DB::transaction(function () use ($report, $admin): Report {
            $report->update(['status' => 'verified']);
            $this->recordLog($report, 'verified', 'Laporan diverifikasi oleh Admin', $admin->id);

            return $report->fresh(['user', 'facility.room', 'logs.changer']);
        });
    }

    public function assign(Report $report, User $admin, string $technicianName): Report
    {
        $this->assertValidStatus(
            $report,
            ['verified', 'reopened'],
            'Teknisi hanya dapat ditugaskan saat status verified atau reopened.'
        );

        return DB::transaction(function () use ($report, $admin, $technicianName): Report {
            $report->update([
                'status' => 'in_progress',
                'technician_name' => $technicianName,
            ]);

            $this->recordLog(
                $report,
                'in_progress',
                "Ditugaskan ke teknisi: {$technicianName}",
                $admin->id
            );

            return $report->fresh(['user', 'facility.room', 'logs.changer']);
        });
    }

    public function markDone(Report $report, User $admin): Report
    {
        $this->assertValidStatus($report, ['in_progress'], 'Laporan hanya dapat diselesaikan dari status in_progress.');

        return DB::transaction(function () use ($report, $admin): Report {
            $now = now();
            $isBreached = (bool) $report->sla_breached
                || ($report->sla_deadline !== null && $now->gt($report->sla_deadline));

            $report->update([
                'status' => 'done',
                'sla_stopped_at' => $now,
                'sla_breached' => $isBreached,
            ]);

            $this->recordLog(
                $report,
                'done',
                'Perbaikan selesai, menunggu konfirmasi pelapor',
                $admin->id,
                $now
            );

            return $report->fresh(['user', 'facility.room', 'logs.changer']);
        });
    }

    public function confirm(Report $report, User $mahasiswa): Report
    {
        $this->assertValidStatus($report, ['done'], 'Laporan hanya dapat dikonfirmasi saat status done.');

        return DB::transaction(function () use ($report, $mahasiswa): Report {
            $report->update(['status' => 'confirmed']);
            $this->recordLog(
                $report,
                'confirmed',
                'Perbaikan dikonfirmasi selesai oleh pelapor',
                $mahasiswa->id
            );

            return $report->fresh(['user', 'facility.room', 'logs.changer']);
        });
    }

    public function reopen(Report $report, User $mahasiswa, string $reopenNote): Report
    {
        $this->assertValidStatus($report, ['done'], 'Laporan hanya dapat dibuka kembali saat status done.');

        return DB::transaction(function () use ($report, $mahasiswa, $reopenNote): Report {
            $report->update([
                'status' => 'reopened',
                'reopen_note' => $reopenNote,
                'sla_stopped_at' => null,
            ]);

            $this->recordLog(
                $report,
                'reopened',
                "Masih rusak: {$reopenNote}",
                $mahasiswa->id
            );

            return $report->fresh(['user', 'facility.room', 'logs.changer']);
        });
    }

    /**
     * @param  list<string>  $allowedStatuses
     */
    private function assertValidStatus(Report $report, array $allowedStatuses, string $message): void
    {
        if (! in_array($report->status, $allowedStatuses, true)) {
            throw ValidationException::withMessages([
                'status' => [$message],
            ]);
        }
    }

    private function recordLog(
        Report $report,
        string $status,
        string $note,
        int $changedBy,
        ?\Illuminate\Support\Carbon $timestamp = null
    ): void {
        ReportLog::create([
            'report_id' => $report->id,
            'status' => $status,
            'note' => $note,
            'changed_by' => $changedBy,
            'created_at' => $timestamp ?? now(),
        ]);
    }
}

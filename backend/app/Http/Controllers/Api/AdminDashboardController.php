<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ReportResource;
use App\Models\Report;
use App\Services\SlaService;
use Illuminate\Http\JsonResponse;

class AdminDashboardController extends Controller
{
    public function __construct(private readonly SlaService $slaService)
    {
    }

    public function index(): JsonResponse
    {
        $this->slaService->syncBreachedActiveReports();

        $agg = Report::query()
            ->selectRaw('COUNT(*) as total')
            ->selectRaw("SUM(CASE WHEN status = 'pending' THEN 1 ELSE 0 END) as pending")
            ->selectRaw("SUM(CASE WHEN status = 'verified' THEN 1 ELSE 0 END) as verified")
            ->selectRaw("SUM(CASE WHEN status = 'in_progress' THEN 1 ELSE 0 END) as in_progress")
            ->selectRaw("SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) as done")
            ->selectRaw("SUM(CASE WHEN status = 'confirmed' THEN 1 ELSE 0 END) as confirmed")
            ->selectRaw("SUM(CASE WHEN status = 'reopened' THEN 1 ELSE 0 END) as reopened")
            ->selectRaw('SUM(CASE WHEN sla_breached = 1 THEN 1 ELSE 0 END) as sla_breached')
            ->first();

        $total = (int) ($agg->total ?? 0);
        $breached = (int) ($agg->sla_breached ?? 0);
        $onTimeRate = $total > 0 ? round((($total - $breached) / $total) * 100, 1) : 100.0;

        $recentReports = Report::query()
            ->with(['user', 'facility.room'])
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->limit(5)
            ->get();

        return response()->json([
            'stats' => [
                'total' => $total,
                'pending' => (int) ($agg->pending ?? 0),
                'verified' => (int) ($agg->verified ?? 0),
                'in_progress' => (int) ($agg->in_progress ?? 0),
                'done' => (int) ($agg->done ?? 0),
                'confirmed' => (int) ($agg->confirmed ?? 0),
                'reopened' => (int) ($agg->reopened ?? 0),
                'sla_breached' => $breached,
                'sla_on_time_rate' => $onTimeRate,
            ],
            'recent_reports' => ReportResource::collection($recentReports),
        ]);
    }
}

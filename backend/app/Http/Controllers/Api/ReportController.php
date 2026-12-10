<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ReportResource;
use App\Models\Facility;
use App\Models\Report;
use App\Services\ReportWorkflowService;
use App\Services\SlaService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class ReportController extends Controller
{
    public function __construct(
        private readonly ReportWorkflowService $workflow,
        private readonly SlaService $slaService
    ) {
    }

    public function index(Request $request): JsonResponse
    {
        $this->slaService->syncBreachedActiveReports();

        $user = $request->user();
        $with = ['user', 'facility.room'];
        if ($request->boolean('with_logs')) {
            $with[] = 'logs.changer';
        }

        $query = Report::query()->with($with);

        if ($user->role === 'mahasiswa') {
            $query->where('user_id', $user->id);
        }

        if ($request->filled('status')) {
            $query->where('status', $request->string('status')->toString());
        }

        if ($request->filled('priority')) {
            $query->where('priority', $request->string('priority')->toString());
        }

        if ($request->has('sla_breached') && $request->input('sla_breached') !== '') {
            $breached = filter_var($request->input('sla_breached'), FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE);
            if ($breached !== null) {
                $query->where('sla_breached', $breached);
            }
        }

        if ($request->filled('search')) {
            $search = trim($request->string('search')->toString());
            $query->where(function ($q) use ($search): void {
                $q->where('description', 'like', "%{$search}%")
                    ->orWhereHas('facility', function ($fq) use ($search): void {
                        $fq->where('name', 'like', "%{$search}%")
                            ->orWhere('qr_code', 'like', "%{$search}%")
                            ->orWhereHas('room', function ($rq) use ($search): void {
                                $rq->where('room_number', 'like', "%{$search}%")
                                    ->orWhere('name', 'like', "%{$search}%");
                            });
                    })
                    ->orWhereHas('user', function ($uq) use ($search): void {
                        $uq->where('name', 'like', "%{$search}%")
                            ->orWhere('username', 'like', "%{$search}%");
                    });
            });
        }

        $reports = $query->orderByDesc('created_at')->orderByDesc('id')->get();

        return response()->json([
            'data' => ReportResource::collection($reports),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'facility_id' => ['required', 'integer', 'exists:facilities,id'],
            'description' => ['required', 'string', 'min:5'],
            'priority' => ['required', Rule::in(['low', 'medium', 'high'])],
            'photo' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ]);

        $facility = Facility::findOrFail($data['facility_id']);
        if ($facility->status !== 'active') {
            throw ValidationException::withMessages([
                'facility_id' => ['Fasilitas sedang tidak aktif.'],
            ]);
        }

        $photoPath = $request->file('photo')->store('reports', 'public');
        $report = $this->workflow->createReport($request->user(), $facility, $data, $photoPath);

        return response()->json([
            'message' => 'Laporan berhasil dikirim.',
            'data' => new ReportResource($report),
        ], 201);
    }

    public function show(Request $request, Report $report): JsonResponse
    {
        $user = $request->user();
        if ($user->role === 'mahasiswa' && $report->user_id !== $user->id) {
            return response()->json([
                'message' => 'Anda tidak memiliki akses untuk tindakan ini.',
            ], 403);
        }

        $report->load(['user', 'facility.room', 'logs.changer']);

        return response()->json([
            'data' => new ReportResource($report),
        ]);
    }

    public function verify(Request $request, Report $report): JsonResponse
    {
        $updated = $this->workflow->verify($report, $request->user());

        return response()->json([
            'message' => 'Laporan berhasil diverifikasi.',
            'data' => new ReportResource($updated),
        ]);
    }

    public function assign(Request $request, Report $report): JsonResponse
    {
        $data = $request->validate([
            'technician_name' => ['required', 'string', 'min:2', 'max:100'],
        ]);

        $updated = $this->workflow->assign($report, $request->user(), trim($data['technician_name']));

        return response()->json([
            'message' => 'Teknisi berhasil ditugaskan.',
            'data' => new ReportResource($updated),
        ]);
    }

    public function done(Request $request, Report $report): JsonResponse
    {
        $updated = $this->workflow->markDone($report, $request->user());

        return response()->json([
            'message' => 'Laporan ditandai selesai.',
            'data' => new ReportResource($updated),
        ]);
    }

    public function confirm(Request $request, Report $report): JsonResponse
    {
        if ($report->user_id !== $request->user()->id) {
            return response()->json([
                'message' => 'Anda tidak memiliki akses untuk tindakan ini.',
            ], 403);
        }

        $updated = $this->workflow->confirm($report, $request->user());

        return response()->json([
            'message' => 'Laporan dikonfirmasi selesai.',
            'data' => new ReportResource($updated),
        ]);
    }

    public function reopen(Request $request, Report $report): JsonResponse
    {
        if ($report->user_id !== $request->user()->id) {
            return response()->json([
                'message' => 'Anda tidak memiliki akses untuk tindakan ini.',
            ], 403);
        }

        $data = $request->validate([
            'reopen_note' => ['required', 'string', 'min:5', 'max:500'],
        ]);

        $updated = $this->workflow->reopen($report, $request->user(), trim($data['reopen_note']));

        return response()->json([
            'message' => 'Laporan dibuka kembali.',
            'data' => new ReportResource($updated),
        ]);
    }
}

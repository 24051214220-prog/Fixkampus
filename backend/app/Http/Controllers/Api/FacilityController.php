<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Facility;
use App\Models\Room;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class FacilityController extends Controller
{
    public function scan(string $qrCode): JsonResponse
    {
        $facility = Facility::query()
            ->with('room')
            ->where('qr_code', trim($qrCode))
            ->where('status', 'active')
            ->first();

        if (! $facility) {
            return response()->json([
                'message' => 'QR Code tidak dikenali.',
            ], 404);
        }

        return response()->json([
            'data' => $this->formatFacility($facility),
        ]);
    }

    public function index(Request $request): JsonResponse
    {
        $query = Facility::query()->with('room');

        if ($request->filled('room_id')) {
            $query->where('room_id', $request->integer('room_id'));
        }

        if ($request->filled('status')) {
            $query->where('status', $request->string('status')->toString());
        }

        if ($request->filled('search')) {
            $search = trim($request->string('search')->toString());
            $query->where(function ($q) use ($search): void {
                $q->where('name', 'like', "%{$search}%")
                    ->orWhere('qr_code', 'like', "%{$search}%");
            });
        }

        $facilities = $query
            ->orderBy('room_id')
            ->orderBy('name')
            ->get()
            ->map(fn (Facility $facility) => $this->formatFacility($facility));

        return response()->json(['data' => $facilities]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'room_id' => ['required', 'exists:rooms,id'],
            'name' => ['required', 'string', 'max:100'],
            'category' => ['nullable', 'string', 'max:50'],
            'qr_code' => ['nullable', 'string', 'max:50', 'unique:facilities,qr_code'],
            'status' => ['nullable', Rule::in(['active', 'inactive'])],
        ]);

        $room = Room::findOrFail($data['room_id']);
        $qrCode = isset($data['qr_code']) && trim($data['qr_code']) !== ''
            ? strtoupper(trim($data['qr_code']))
            : $this->generateUniqueQrCode($room->room_number, $data['name']);

        $facility = Facility::create([
            'room_id' => $room->id,
            'name' => trim($data['name']),
            'category' => isset($data['category']) && trim($data['category']) !== '' ? trim($data['category']) : 'Umum',
            'qr_code' => $qrCode,
            'status' => $data['status'] ?? 'active',
        ]);

        $facility->load('room');

        return response()->json([
            'message' => 'Fasilitas berhasil ditambahkan.',
            'data' => $this->formatFacility($facility),
        ], 201);
    }

    public function update(Request $request, Facility $facility): JsonResponse
    {
        $data = $request->validate([
            'room_id' => ['required', 'exists:rooms,id'],
            'name' => ['required', 'string', 'max:100'],
            'category' => ['nullable', 'string', 'max:50'],
            'qr_code' => ['nullable', 'string', 'max:50', Rule::unique('facilities', 'qr_code')->ignore($facility->id)],
            'status' => ['nullable', Rule::in(['active', 'inactive'])],
        ]);

        $room = Room::findOrFail($data['room_id']);
        $qrCode = isset($data['qr_code']) && trim($data['qr_code']) !== ''
            ? strtoupper(trim($data['qr_code']))
            : $facility->qr_code;

        $facility->update([
            'room_id' => $room->id,
            'name' => trim($data['name']),
            'category' => isset($data['category']) && trim($data['category']) !== '' ? trim($data['category']) : 'Umum',
            'qr_code' => $qrCode,
            'status' => $data['status'] ?? $facility->status,
        ]);

        $facility->load('room');

        return response()->json([
            'message' => 'Fasilitas berhasil diperbarui.',
            'data' => $this->formatFacility($facility),
        ]);
    }

    public function destroy(Facility $facility): JsonResponse
    {
        $facility->delete();

        return response()->json([
            'message' => 'Fasilitas berhasil dihapus.',
        ]);
    }

    private function generateUniqueQrCode(string $roomNumber, string $facilityName): string
    {
        $roomSlug = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', str_ireplace('Room', '', $roomNumber)) ?? '');
        $roomSlug = substr($roomSlug !== '' ? $roomSlug : 'RM', 0, 12);

        $nameSlug = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', $facilityName) ?? '');
        $nameSlug = substr($nameSlug !== '' ? $nameSlug : 'FAS', 0, 10);

        $seq = 1;
        do {
            $suffix = str_pad((string) $seq, 2, '0', STR_PAD_LEFT);
            $candidate = substr("FIX-SI-{$roomSlug}-{$nameSlug}", 0, 48).$suffix;
            $seq++;
        } while (Facility::where('qr_code', $candidate)->exists());

        return $candidate;
    }

    private function formatFacility(Facility $facility): array
    {
        return [
            'id' => $facility->id,
            'room_id' => $facility->room_id,
            'name' => $facility->name,
            'category' => $facility->category,
            'qr_code' => $facility->qr_code,
            'status' => $facility->status,
            'room' => $facility->room ? [
                'id' => $facility->room->id,
                'floor' => $facility->room->floor,
                'room_number' => $facility->room->room_number,
                'name' => $facility->room->name,
            ] : null,
        ];
    }
}

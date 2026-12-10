<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Facility;
use App\Models\Room;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class RoomController extends Controller
{
    public function scan(string $qrCode): JsonResponse
    {
        $code = trim($qrCode);

        $room = Room::query()
            ->with(['facilities' => function ($query): void {
                $query->where('status', 'active')->orderBy('name');
            }])
            ->where('qr_code', $code)
            ->first();

        $preselectedFacilityId = null;

        if (! $room) {
            $facility = Facility::query()
                ->with(['room.facilities' => function ($query): void {
                    $query->where('status', 'active')->orderBy('name');
                }])
                ->where('qr_code', $code)
                ->where('status', 'active')
                ->first();

            if ($facility && $facility->room) {
                $room = $facility->room;
                $preselectedFacilityId = $facility->id;
            }
        }

        if (! $room) {
            return response()->json([
                'message' => 'QR Code ruangan tidak dikenali.',
            ], 404);
        }

        return response()->json([
            'data' => [
                'room' => [
                    'id' => $room->id,
                    'floor' => $room->floor,
                    'room_number' => $room->room_number,
                    'name' => $room->name,
                    'qr_code' => $room->qr_code,
                    'facilities_count' => $room->facilities->count(),
                ],
                'facilities' => $room->facilities->map(fn (Facility $f) => [
                    'id' => $f->id,
                    'room_id' => $f->room_id,
                    'name' => $f->name,
                    'category' => $f->category,
                    'qr_code' => $f->qr_code,
                    'status' => $f->status,
                ])->values(),
                'preselected_facility_id' => $preselectedFacilityId,
            ],
        ]);
    }

    public function index(): JsonResponse
    {
        $rooms = Room::query()
            ->withCount('facilities')
            ->orderBy('floor')
            ->orderBy('room_number')
            ->get()
            ->map(fn (Room $room) => [
                'id' => $room->id,
                'floor' => $room->floor,
                'room_number' => $room->room_number,
                'name' => $room->name,
                'qr_code' => $room->qr_code,
                'facilities_count' => $room->facilities_count,
            ]);

        return response()->json(['data' => $rooms]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'floor' => ['required', 'string', 'max:50'],
            'room_number' => ['required', 'string', 'max:50'],
            'name' => ['required', 'string', 'max:100'],
            'qr_code' => ['nullable', 'string', 'max:50', 'unique:rooms,qr_code'],
        ]);

        $qrCode = isset($data['qr_code']) && trim($data['qr_code']) !== ''
            ? strtoupper(trim($data['qr_code']))
            : $this->generateUniqueRoomQr($data['room_number']);

        $room = Room::create([
            'floor' => trim($data['floor']),
            'room_number' => trim($data['room_number']),
            'name' => trim($data['name']),
            'qr_code' => $qrCode,
        ]);

        return response()->json([
            'message' => 'Ruangan berhasil disimpan.',
            'data' => $room,
        ], 201);
    }

    public function update(Request $request, Room $room): JsonResponse
    {
        $data = $request->validate([
            'floor' => ['required', 'string', 'max:50'],
            'room_number' => ['required', 'string', 'max:50'],
            'name' => ['required', 'string', 'max:100'],
            'qr_code' => ['nullable', 'string', 'max:50', Rule::unique('rooms', 'qr_code')->ignore($room->id)],
        ]);

        $qrCode = isset($data['qr_code']) && trim($data['qr_code']) !== ''
            ? strtoupper(trim($data['qr_code']))
            : ($room->qr_code ?? $this->generateUniqueRoomQr($data['room_number']));

        $room->update([
            'floor' => trim($data['floor']),
            'room_number' => trim($data['room_number']),
            'name' => trim($data['name']),
            'qr_code' => $qrCode,
        ]);

        return response()->json([
            'message' => 'Ruangan berhasil disimpan.',
            'data' => $room->fresh(),
        ]);
    }

    public function destroy(Room $room): JsonResponse
    {
        $room->delete();

        return response()->json([
            'message' => 'Ruangan berhasil dihapus.',
        ]);
    }

    private function generateUniqueRoomQr(string $roomNumber): string
    {
        $slug = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', str_ireplace('Room', '', $roomNumber)) ?? '');
        $slug = substr($slug !== '' ? $slug : 'ROOM', 0, 14);

        $candidate = "FIX-SI-{$slug}";
        $seq = 1;
        while (Room::where('qr_code', $candidate)->exists()) {
            $suffix = str_pad((string) $seq, 2, '0', STR_PAD_LEFT);
            $candidate = substr("FIX-SI-{$slug}", 0, 48).$suffix;
            $seq++;
        }

        return $candidate;
    }
}

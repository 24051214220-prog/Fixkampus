<?php

namespace Tests\Feature;

use App\Models\Facility;
use App\Models\Report;
use App\Models\Room;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class FixkampusApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_auth_login_me_logout_and_invalid_credentials(): void
    {
        $this->getJson('/api/me')->assertStatus(401)->assertJson(['message' => 'Unauthenticated.']);

        $this->postJson('/api/login', [
            'username' => '24051214220',
            'password' => 'wrongpass',
        ])->assertStatus(401)->assertJson(['message' => 'NIM/Username atau password salah.']);

        $mhsRes = $this->postJson('/api/login', [
            'username' => '24051214220',
            'password' => 'reza123',
        ])->assertOk()->assertJsonPath('user.role', 'mahasiswa');

        $token = $mhsRes->json('token');

        $this->withToken($token)->getJson('/api/me')
            ->assertOk()
            ->assertJsonPath('user.username', '24051214220');

        $this->withToken($token)->postJson('/api/logout')->assertOk();

        $this->postJson('/api/login', [
            'username' => 'admin',
            'password' => 'admin123',
        ])->assertOk()->assertJsonPath('user.role', 'admin');

        // Public mahasiswa registration always assigns mahasiswa role
        $regRes = $this->postJson('/api/register', [
            'name' => 'Alya Putri Ramadhani',
            'username' => '23051204123',
            'password' => 'alya1234',
            'password_confirmation' => 'alya1234',
            'role' => 'admin',
        ])->assertStatus(201)
            ->assertJsonPath('user.role', 'mahasiswa')
            ->assertJsonPath('user.username', '23051204123');

        $this->assertNotEmpty($regRes->json('token'));

        // Duplicate username rejected with 422
        $this->postJson('/api/register', [
            'name' => 'Alya Duplicate',
            'username' => '23051204123',
            'password' => 'alya1234',
            'password_confirmation' => 'alya1234',
        ])->assertStatus(422);

        // Avatar upload updates user.avatar_path
        Storage::fake('public');
        $avatar = UploadedFile::fake()->image('avatar.jpg', 300, 300);
        $avatarRes = $this->withToken($regRes->json('token'))
            ->post('/api/profile/avatar', ['avatar' => $avatar], ['Accept' => 'application/json'])
            ->assertOk();
        $avatarPath = $avatarRes->json('user.avatar_path');
        $this->assertNotEmpty($avatarPath);
        Storage::disk('public')->assertExists($avatarPath);
    }

    public function test_role_protection_403_across_endpoints(): void
    {
        $mahasiswa = User::where('username', '24051214220')->firstOrFail();
        $admin = User::where('username', 'admin')->firstOrFail();
        $otherMahasiswa = User::create([
            'name' => 'Mahasiswa Lain',
            'username' => '24051214999',
            'password' => Hash::make('secret123'),
            'role' => 'mahasiswa',
        ]);

        $facility = Facility::firstOrFail();
        $report = Report::create([
            'user_id' => $mahasiswa->id,
            'facility_id' => $facility->id,
            'description' => 'Testing role protection report.',
            'priority' => 'medium',
            'status' => 'pending',
            'sla_deadline' => now()->addHours(48),
        ]);

        // Mahasiswa cannot access admin routes
        $this->actingAs($mahasiswa, 'sanctum')
            ->getJson('/api/admin/dashboard')
            ->assertStatus(403);

        $this->actingAs($mahasiswa, 'sanctum')
            ->postJson("/api/reports/{$report->id}/verify")
            ->assertStatus(403);

        $this->actingAs($mahasiswa, 'sanctum')
            ->postJson('/api/rooms', ['floor' => '3rd', 'room_number' => '3.1', 'name' => 'Test'])
            ->assertStatus(403);

        // Admin cannot submit/confirm/reopen as mahasiswa
        $this->actingAs($admin, 'sanctum')
            ->postJson('/api/reports', [])
            ->assertStatus(403);

        $this->actingAs($admin, 'sanctum')
            ->postJson("/api/reports/{$report->id}/confirm")
            ->assertStatus(403);

        // Another mahasiswa cannot view or confirm/reopen someone else's report
        $this->actingAs($otherMahasiswa, 'sanctum')
            ->getJson("/api/reports/{$report->id}")
            ->assertStatus(403);

        $this->actingAs($otherMahasiswa, 'sanctum')
            ->getJson('/api/reports')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }

    public function test_qr_scan_and_master_data_crud(): void
    {
        $mahasiswa = User::where('username', '24051214220')->firstOrFail();
        $admin = User::where('username', 'admin')->firstOrFail();

        $this->actingAs($mahasiswa, 'sanctum')
            ->getJson('/api/rooms/scan/FIX-SI-A100101')
            ->assertOk()
            ->assertJsonPath('data.room.room_number', 'R A10.01.01')
            ->assertJsonCount(3, 'data.facilities');

        $this->actingAs($mahasiswa, 'sanctum')
            ->getJson('/api/rooms/scan/QR-RUANGAN-PALSU')
            ->assertStatus(404)
            ->assertJson(['message' => 'QR Code ruangan tidak dikenali.']);

        $this->actingAs($mahasiswa, 'sanctum')
            ->getJson('/api/facilities/scan/FIX-SI-A100101-AC01')
            ->assertOk()
            ->assertJsonPath('data.name', 'AC')
            ->assertJsonPath('data.room.room_number', 'R A10.01.01');

        $this->actingAs($mahasiswa, 'sanctum')
            ->getJson('/api/facilities/scan/QR-PALSU-999')
            ->assertStatus(404)
            ->assertJson(['message' => 'QR Code tidak dikenali.']);

        // Admin CRUD Room
        $roomRes = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/rooms', [
                'floor' => '3rd Floor',
                'room_number' => 'Room 10.03.01',
                'name' => 'Ruang Seminar',
            ])->assertStatus(201);

        $roomId = $roomRes->json('data.id');

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/rooms/{$roomId}", [
                'floor' => '3rd Floor',
                'room_number' => 'Room 10.03.01',
                'name' => 'Ruang Seminar SI',
            ])->assertOk();

        // Admin CRUD Facility with auto-generated QR code
        $facRes = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/facilities', [
                'room_id' => $roomId,
                'name' => 'Smart TV',
                'category' => 'Elektronik',
            ])->assertStatus(201);

        $qrCode = $facRes->json('data.qr_code');
        $facilityId = $facRes->json('data.id');
        $this->assertStringStartsWith('FIX-SI-', $qrCode);

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/facilities/{$facilityId}", [
                'room_id' => $roomId,
                'name' => 'Smart TV 65',
                'category' => 'Elektronik',
                'status' => 'inactive',
            ])->assertOk();

        // Inactive facility cannot be scanned
        $this->actingAs($mahasiswa, 'sanctum')
            ->getJson("/api/facilities/scan/{$qrCode}")
            ->assertStatus(404);

        $this->actingAs($admin, 'sanctum')->deleteJson("/api/facilities/{$facilityId}")->assertOk();
        $this->actingAs($admin, 'sanctum')->deleteJson("/api/rooms/{$roomId}")->assertOk();
    }

    public function test_full_report_workflow_sla_reopen_confirm_and_dashboard(): void
    {
        Storage::fake('public');

        $mahasiswa = User::where('username', '24051214220')->firstOrFail();
        $admin = User::where('username', 'admin')->firstOrFail();
        $facility = Facility::where('qr_code', 'FIX-SI-A100101-AC01')->firstOrFail();

        // 1. Submit report with photo (high priority -> 24h SLA)
        $photo = UploadedFile::fake()->image('ac_rusak.jpg', 600, 600);
        $submitRes = $this->actingAs($mahasiswa, 'sanctum')
            ->post('/api/reports', [
                'facility_id' => $facility->id,
                'description' => 'AC bocor dan tidak dingin sama sekali.',
                'priority' => 'high',
                'photo' => $photo,
            ], ['Accept' => 'application/json'])
            ->assertStatus(201)
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.sla_breached', false);

        $reportId = $submitRes->json('data.id');
        $photoPath = $submitRes->json('data.photo_path');
        Storage::disk('public')->assertExists($photoPath);
        $this->assertGreaterThan(0, $submitRes->json('data.sla_remaining_seconds'));

        // Invalid transition check: cannot assign while pending
        $this->actingAs($admin, 'sanctum')
            ->postJson("/api/reports/{$reportId}/assign", ['technician_name' => 'Pak Budi'])
            ->assertStatus(422);

        // 2. Admin Verify -> verified
        $this->actingAs($admin, 'sanctum')
            ->postJson("/api/reports/{$reportId}/verify")
            ->assertOk()
            ->assertJsonPath('data.status', 'verified');

        // 3. Admin Assign -> in_progress
        $this->actingAs($admin, 'sanctum')
            ->postJson("/api/reports/{$reportId}/assign", [
                'technician_name' => 'Pak Budi - Teknisi Gedung',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'in_progress')
            ->assertJsonPath('data.technician_name', 'Pak Budi - Teknisi Gedung');

        // 4. Admin Done -> done (SLA timer stops)
        $doneRes = $this->actingAs($admin, 'sanctum')
            ->postJson("/api/reports/{$reportId}/done")
            ->assertOk()
            ->assertJsonPath('data.status', 'done')
            ->assertJsonPath('data.sla_remaining_seconds', 0);

        $this->assertNotNull($doneRes->json('data.sla_stopped_at'));

        // 5. Mahasiswa Reopen requires reopen_note
        $this->actingAs($mahasiswa, 'sanctum')
            ->postJson("/api/reports/{$reportId}/reopen", [])
            ->assertStatus(422);

        $reopenRes = $this->actingAs($mahasiswa, 'sanctum')
            ->postJson("/api/reports/{$reportId}/reopen", [
                'reopen_note' => 'Masih menetes air dari unit indoor.',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'reopened')
            ->assertJsonPath('data.reopen_note', 'Masih menetes air dari unit indoor.')
            ->assertJsonPath('data.sla_stopped_at', null);

        $this->assertGreaterThan(0, $reopenRes->json('data.sla_remaining_seconds'));

        // 6. Admin Re-assign -> in_progress -> done
        $this->actingAs($admin, 'sanctum')
            ->postJson("/api/reports/{$reportId}/assign", [
                'technician_name' => 'Pak Budi - Teknisi Gedung',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'in_progress');

        $this->actingAs($admin, 'sanctum')
            ->postJson("/api/reports/{$reportId}/done")
            ->assertOk()
            ->assertJsonPath('data.status', 'done');

        // 7. Mahasiswa Confirm -> confirmed
        $confirmRes = $this->actingAs($mahasiswa, 'sanctum')
            ->postJson("/api/reports/{$reportId}/confirm")
            ->assertOk()
            ->assertJsonPath('data.status', 'confirmed')
            ->assertJsonPath('data.sla_remaining_seconds', 0);

        $logs = $confirmRes->json('data.logs');
        $this->assertCount(8, $logs);
        $this->assertSame(
            ['pending', 'verified', 'in_progress', 'done', 'reopened', 'in_progress', 'done', 'confirmed'],
            array_column($logs, 'status')
        );
        $this->assertArrayHasKey('name', $logs[0]['changed_by']);
        $this->assertArrayHasKey('role', $logs[0]['changed_by']);

        // 8. Admin Dashboard stats + overdue SLA sync
        $overdueReport = Report::create([
            'user_id' => $mahasiswa->id,
            'facility_id' => $facility->id,
            'description' => 'Overdue sample report.',
            'priority' => 'medium',
            'status' => 'pending',
            'sla_deadline' => now()->subHour(),
        ]);

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/dashboard')
            ->assertOk()
            ->assertJsonPath('stats.total', 2)
            ->assertJsonPath('stats.confirmed', 1)
            ->assertJsonPath('stats.pending', 1)
            ->assertJsonPath('stats.sla_breached', 1)
            ->assertJsonPath('stats.sla_on_time_rate', 50);
    }
}

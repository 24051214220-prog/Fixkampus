<?php

namespace Database\Seeders;

use App\Models\Facility;
use App\Models\Room;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        User::updateOrCreate(
            ['username' => '24051214220'],
            [
                'name' => 'Reza Mortasefi',
                'password' => Hash::make('reza123'),
                'role' => 'mahasiswa',
            ]
        );

        User::updateOrCreate(
            ['username' => 'admin'],
            [
                'name' => 'Budi Santoso',
                'password' => Hash::make('admin123'),
                'role' => 'admin',
            ]
        );

        $rooms = [];

        // Lantai 1: R A10.01.01 - R A10.01.16
        for ($i = 1; $i <= 16; $i++) {
            $num = str_pad((string) $i, 2, '0', STR_PAD_LEFT);
            $rooms[] = [
                'floor' => 'Lantai 1',
                'room_number' => "R A10.01.{$num}",
                'name' => "Ruang A10.01.{$num}",
                'qr_code' => "FIX-SI-A1001{$num}",
                'is_lab' => false,
            ];
        }

        // Lantai 2: R A10.02.01 - R A10.02.16
        for ($i = 1; $i <= 16; $i++) {
            $num = str_pad((string) $i, 2, '0', STR_PAD_LEFT);
            $rooms[] = [
                'floor' => 'Lantai 2',
                'room_number' => "R A10.02.{$num}",
                'name' => "Ruang A10.02.{$num}",
                'qr_code' => "FIX-SI-A1002{$num}",
                'is_lab' => false,
            ];
        }

        // Lantai 3: R A10.03.01 - R A10.03.08 + 4 Laboratorium
        for ($i = 1; $i <= 8; $i++) {
            $num = str_pad((string) $i, 2, '0', STR_PAD_LEFT);
            $rooms[] = [
                'floor' => 'Lantai 3',
                'room_number' => "R A10.03.{$num}",
                'name' => "Ruang A10.03.{$num}",
                'qr_code' => "FIX-SI-A1003{$num}",
                'is_lab' => false,
            ];
        }

        $labs = [
            ['room_number' => 'Lab RPL', 'name' => 'Laboratorium Rekayasa Perangkat Lunak', 'qr_code' => 'FIX-SI-LABRPL'],
            ['room_number' => 'Lab Multimedia', 'name' => 'Laboratorium Multimedia Kreatif', 'qr_code' => 'FIX-SI-LABMMK'],
            ['room_number' => 'Lab SI', 'name' => 'Laboratorium Sistem Informasi', 'qr_code' => 'FIX-SI-LABSI'],
            ['room_number' => 'Lab Jaringan', 'name' => 'Laboratorium Jaringan', 'qr_code' => 'FIX-SI-LABJAR'],
        ];
        foreach ($labs as $lab) {
            $rooms[] = [
                'floor' => 'Lantai 3',
                'room_number' => $lab['room_number'],
                'name' => $lab['name'],
                'qr_code' => $lab['qr_code'],
                'is_lab' => true,
            ];
        }

        // Lantai 4: A10.04.01 - A10.04.08
        for ($i = 1; $i <= 8; $i++) {
            $num = str_pad((string) $i, 2, '0', STR_PAD_LEFT);
            $rooms[] = [
                'floor' => 'Lantai 4',
                'room_number' => "A10.04.{$num}",
                'name' => "Ruang A10.04.{$num}",
                'qr_code' => "FIX-SI-A1004{$num}",
                'is_lab' => false,
            ];
        }

        DB::transaction(function () use ($rooms): void {
            $now = now();
            $facilityRows = [];

            foreach ($rooms as $item) {
                $room = Room::updateOrCreate(
                    ['qr_code' => $item['qr_code']],
                    [
                        'floor' => $item['floor'],
                        'room_number' => $item['room_number'],
                        'name' => $item['name'],
                    ]
                );

                $templates = $item['is_lab']
                    ? [
                        ['suffix' => 'PC01', 'name' => 'PC Praktikum', 'category' => 'Komputer'],
                        ['suffix' => 'AC01', 'name' => 'AC', 'category' => 'Elektronik'],
                        ['suffix' => 'PROY01', 'name' => 'Proyektor', 'category' => 'Elektronik'],
                        ['suffix' => 'KURSI01', 'name' => 'Kursi Lab', 'category' => 'Furnitur'],
                    ]
                    : [
                        ['suffix' => 'AC01', 'name' => 'AC', 'category' => 'Elektronik'],
                        ['suffix' => 'TV01', 'name' => 'LED TV', 'category' => 'Elektronik'],
                        ['suffix' => 'PROY01', 'name' => 'Proyektor', 'category' => 'Elektronik'],
                    ];

                foreach ($templates as $tpl) {
                    $facilityRows[] = [
                        'room_id' => $room->id,
                        'name' => $tpl['name'],
                        'category' => $tpl['category'],
                        'qr_code' => "{$item['qr_code']}-{$tpl['suffix']}",
                        'status' => 'active',
                        'created_at' => $now,
                        'updated_at' => $now,
                    ];
                }
            }

            if (Facility::count() === 0 && $facilityRows !== []) {
                Facility::insert($facilityRows);
            }
        });
    }
}

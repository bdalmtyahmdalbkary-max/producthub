<?php

namespace Database\Seeders;

use App\Models\Product;
use App\Models\User;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            ProductSeeder::class,
        ]);

        // Demo student account: student@producthub.test / Password123
        $user = User::firstOrCreate(
            ['email' => 'student@producthub.test'],
            ['name' => 'Demo Student', 'password' => 'Password123']
        );

        $user->favorites()->syncWithoutDetaching(
            Product::query()->limit(2)->pluck('id')->all()
        );
    }
}
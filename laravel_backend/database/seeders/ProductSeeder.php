<?php

namespace Database\Seeders;

use App\Models\Product;
use Illuminate\Database\Seeder;

class ProductSeeder extends Seeder
{
    /**
     * Catalog rows stored in MySQL. The Flutter app never hardcodes these;
     * it always reads them through GET /api/products.
     */
    public function run(): void
    {
        $products = [
            [
                'name' => 'Aurora Wireless Headphones',
                'category' => 'Audio',
                'price' => 249.00,
                'description' => 'Over-ear wireless headphones with active noise cancelling, 40-hour battery life and a lightweight memory-foam headband.',
                'image_url' => 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&w=800&q=80',
                'stock' => 24,
            ],
            [
                'name' => 'Nimbus Smart Watch',
                'category' => 'Wearables',
                'price' => 189.50,
                'description' => 'Fitness smart watch with heart-rate tracking, sleep analysis, GPS and a 7-day battery. Water resistant to 50m.',
                'image_url' => 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&fit=crop&w=800&q=80',
                'stock' => 15,
            ],
            [
                'name' => 'Lumen Desk Lamp',
                'category' => 'Home',
                'price' => 79.00,
                'description' => 'Minimal LED desk lamp with three colour temperatures, touch dimming and a USB-C charging port in the base.',
                'image_url' => 'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?auto=format&fit=crop&w=800&q=80',
                'stock' => 40,
            ],
            [
                'name' => 'Orbit Mechanical Keyboard',
                'category' => 'Accessories',
                'price' => 129.99,
                'description' => 'Compact 75% mechanical keyboard with hot-swappable switches, PBT keycaps and both Bluetooth and USB-C connectivity.',
                'image_url' => 'https://images.unsplash.com/photo-1587829741301-dc798b83add3?auto=format&fit=crop&w=800&q=80',
                'stock' => 32,
            ],
            [
                'name' => 'Terra Ceramic Mug',
                'category' => 'Home',
                'price' => 24.00,
                'description' => 'Hand-glazed 350ml ceramic mug. Dishwasher and microwave safe, with a comfortable oversized handle.',
                'image_url' => 'https://images.unsplash.com/photo-1514228742587-6b1558fcca3d?auto=format&fit=crop&w=800&q=80',
                'stock' => 120,
            ],
            [
                'name' => 'Vela Running Shoes',
                'category' => 'Sport',
                'price' => 139.00,
                'description' => 'Breathable mesh running shoes with responsive foam cushioning and a grippy rubber outsole for daily training.',
                'image_url' => 'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&w=800&q=80',
                'stock' => 18,
            ],
            [
                'name' => 'Pico Bluetooth Speaker',
                'category' => 'Audio',
                'price' => 59.90,
                'description' => 'Pocket-sized waterproof speaker with 12 hours of playback and a built-in strap for bikes and backpacks.',
                'image_url' => 'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?auto=format&fit=crop&w=800&q=80',
                'stock' => 55,
            ],
            [
                'name' => 'Atlas Leather Backpack',
                'category' => 'Bags',
                'price' => 199.00,
                'description' => 'Full-grain leather backpack with a padded 15-inch laptop sleeve, magnetic closures and an anti-theft back pocket.',
                'image_url' => 'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?auto=format&fit=crop&w=800&q=80',
                'stock' => 9,
            ],
            [
                'name' => 'Solstice Sunglasses',
                'category' => 'Accessories',
                'price' => 89.00,
                'description' => 'Polarised UV400 sunglasses with a lightweight acetate frame and a hard travel case included.',
                'image_url' => 'https://images.unsplash.com/photo-1511499767150-a48a237f0083?auto=format&fit=crop&w=800&q=80',
                'stock' => 27,
            ],
            [
                'name' => 'Fern Indoor Plant Pot',
                'category' => 'Home',
                'price' => 34.50,
                'description' => 'Self-watering ceramic planter with a matte finish and a hidden reservoir that keeps plants hydrated for two weeks.',
                'image_url' => 'https://images.unsplash.com/photo-1485955900006-10f4d324d411?auto=format&fit=crop&w=800&q=80',
                'stock' => 64,
            ],
        ];

        foreach ($products as $product) {
            Product::updateOrCreate(
                ['name' => $product['name']],
                $product
            );
        }
    }
}
<?php

namespace Database\Factories;

use App\Models\Product;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Product>
 */
class ProductFactory extends Factory
{
    protected $model = Product::class;

    public function definition(): array
    {
        return [
            'name' => fake()->unique()->words(3, true),
            'category' => fake()->randomElement(['Audio', 'Home', 'Sport', 'Accessories']),
            'price' => fake()->randomFloat(2, 10, 500),
            'description' => fake()->paragraph(),
            'image_url' => 'https://example.com/product.jpg',
            'stock' => fake()->numberBetween(1, 50),
        ];
    }
}
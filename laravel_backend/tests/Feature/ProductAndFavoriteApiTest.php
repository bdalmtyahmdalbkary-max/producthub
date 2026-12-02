<?php

namespace Tests\Feature;

use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ProductAndFavoriteApiTest extends TestCase
{
    use RefreshDatabase;

    private function actingAsUser(): array
    {
        $user = User::factory()->create();

        return [$user, ['Authorization' => 'Bearer '.$user->createToken('test')->plainTextToken]];
    }

    public function test_products_are_returned_from_database(): void
    {
        Product::factory()->count(3)->create(['category' => 'Audio']);
        [$user, $headers] = $this->actingAsUser();

        $this->withHeaders($headers)
            ->getJson('/api/products')
            ->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonPath('meta.total', 3)
            ->assertJsonStructure(['data' => [['id', 'name', 'category', 'price', 'description', 'image_url', 'is_favorite']]]);
    }

    public function test_products_support_search_and_category_filter(): void
    {
        Product::factory()->create(['name' => 'Orbit Keyboard', 'category' => 'Accessories']);
        Product::factory()->create(['name' => 'Terra Mug', 'category' => 'Home']);

        [, $headers] = $this->actingAsUser();

        $this->withHeaders($headers)
            ->getJson('/api/products?search=Orbit')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Orbit Keyboard');

        $this->withHeaders($headers)
            ->getJson('/api/products?category=Home')
            ->assertOk()
            ->assertJsonCount(1, 'data');
    }

    public function test_product_details_endpoint_returns_single_product(): void
    {
        $product = Product::factory()->create();
        [, $headers] = $this->actingAsUser();

        $this->withHeaders($headers)
            ->getJson("/api/products/{$product->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $product->id);
    }

    public function test_unknown_product_returns_404(): void
    {
        [, $headers] = $this->actingAsUser();

        $this->withHeaders($headers)->getJson('/api/products/9999')->assertNotFound();
    }

    public function test_user_can_add_list_and_remove_favorites(): void
    {
        $product = Product::factory()->create();
        [$user, $headers] = $this->actingAsUser();

        $this->withHeaders($headers)
            ->postJson("/api/favorites/{$product->id}")
            ->assertCreated();

        $this->assertDatabaseHas('favorites', [
            'user_id' => $user->id,
            'product_id' => $product->id,
        ]);

        $this->withHeaders($headers)
            ->getJson('/api/favorites')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.is_favorite', true);

        $this->withHeaders($headers)
            ->getJson('/api/products')
            ->assertJsonPath('data.0.is_favorite', true);

        $this->withHeaders($headers)
            ->deleteJson("/api/favorites/{$product->id}")
            ->assertOk();

        $this->assertDatabaseCount('favorites', 0);
    }

    public function test_adding_same_favorite_twice_does_not_duplicate(): void
    {
        $product = Product::factory()->create();
        [, $headers] = $this->actingAsUser();

        $this->withHeaders($headers)->postJson("/api/favorites/{$product->id}")->assertCreated();
        $this->withHeaders($headers)->postJson("/api/favorites/{$product->id}")->assertCreated();

        $this->assertDatabaseCount('favorites', 1);
    }

    public function test_favorites_are_isolated_between_users(): void
    {
        $product = Product::factory()->create();

        $first = User::factory()->create();
        $first->favorites()->attach($product->id);

        $second = User::factory()->create();
        $token = $second->createToken('test')->plainTextToken;

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/favorites')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }
}
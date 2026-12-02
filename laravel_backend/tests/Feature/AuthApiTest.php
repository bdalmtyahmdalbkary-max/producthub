<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_register_and_receives_token(): void
    {
        $response = $this->postJson('/api/register', [
            'name' => 'Sara Ali',
            'email' => 'sara@example.com',
            'password' => 'Password123',
            'password_confirmation' => 'Password123',
        ]);

        $response->assertCreated()
            ->assertJsonStructure(['message', 'token', 'token_type', 'user' => ['id', 'name', 'email']]);

        $this->assertDatabaseHas('users', ['email' => 'sara@example.com']);
        $this->assertNotNull($response->json('token'));
    }

    public function test_register_rejects_duplicate_email(): void
    {
        User::factory()->create(['email' => 'sara@example.com']);

        $this->postJson('/api/register', [
            'name' => 'Sara Ali',
            'email' => 'sara@example.com',
            'password' => 'Password123',
            'password_confirmation' => 'Password123',
        ])->assertStatus(422)->assertJsonValidationErrors('email');
    }

    public function test_register_validates_all_fields(): void
    {
        $this->postJson('/api/register', [])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['name', 'email', 'password']);
    }

    public function test_user_can_login_with_valid_credentials(): void
    {
        User::factory()->create([
            'email' => 'student@example.com',
            'password' => 'Password123',
        ]);

        $this->postJson('/api/login', [
            'email' => 'student@example.com',
            'password' => 'Password123',
        ])->assertOk()->assertJsonStructure(['token', 'user']);
    }

    public function test_login_fails_with_wrong_password(): void
    {
        User::factory()->create([
            'email' => 'student@example.com',
            'password' => 'Password123',
        ]);

        $this->postJson('/api/login', [
            'email' => 'student@example.com',
            'password' => 'WrongPass1',
        ])->assertStatus(422)->assertJsonValidationErrors('email');
    }

    public function test_protected_routes_require_token(): void
    {
        $this->getJson('/api/products')->assertUnauthorized();
        $this->getJson('/api/user')->assertUnauthorized();
    }

    public function test_authenticated_user_can_fetch_profile(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('test')->plainTextToken;

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/user')
            ->assertOk()
            ->assertJsonPath('user.email', $user->email);
    }

    public function test_logout_revokes_only_current_token(): void
    {
        $user = User::factory()->create();
        $first = $user->createToken('phone')->plainTextToken;
        $second = $user->createToken('tablet')->plainTextToken;

        $this->withHeader('Authorization', "Bearer {$first}")
            ->postJson('/api/logout')
            ->assertOk();

        $this->assertCount(1, $user->fresh()->tokens()->get());

        $this->withHeader('Authorization', "Bearer {$second}")
            ->getJson('/api/user')
            ->assertOk();
    }
}
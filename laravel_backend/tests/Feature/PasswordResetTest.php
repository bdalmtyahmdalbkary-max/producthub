<?php

namespace Tests\Feature;

use App\Models\PasswordResetCode;
use App\Models\User;
use App\Notifications\VerificationCodeNotification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Notification;
use Tests\TestCase;

class PasswordResetTest extends TestCase
{
    use RefreshDatabase;

    public function test_forgot_password_sends_notification_and_stores_hashed_code(): void
    {
        Notification::fake();
        $user = User::factory()->create(['email' => 'sara@example.com']);

        $this->postJson('/api/forgot-password', ['email' => 'sara@example.com'])
            ->assertCreated();

        Notification::assertSentTo($user, VerificationCodeNotification::class);

        $record = PasswordResetCode::first();
        $this->assertNotNull($record);
        $this->assertSame(0, $record->attempts);
        $this->assertStringStartsWith('$2y$', $record->code_hash); // bcrypt, not plain text
        $this->assertNull($record->verified_at);
        $this->assertTrue($record->expires_at->isFuture());
    }

    public function test_forgot_password_does_not_reveal_unknown_email(): void
    {
        Notification::fake();

        $this->postJson('/api/forgot-password', ['email' => 'ghost@example.com'])
            ->assertOk()
            ->assertJsonPath('message', 'If this email is registered, a verification code has been sent.');

        Notification::assertNothingSent();
    }

    public function test_full_reset_flow_with_real_otp(): void
    {
        Notification::fake();
        $user = User::factory()->create(['email' => 'sara@example.com']);

        // The same row the controller writes, with a known code so the test
        // does not need to read the generated value back from the mail.
        PasswordResetCode::create([
            'user_id' => $user->id,
            'email' => 'sara@example.com',
            'code_hash' => Hash::make('123456'),
            'expires_at' => now()->addMinutes(15),
        ]);

        $verify = $this->postJson('/api/verify-code', [
            'email' => 'sara@example.com',
            'code' => '123456',
        ])->assertOk()->assertJsonStructure(['reset_token']);

        $resetToken = $verify->json('reset_token');

        $this->postJson('/api/reset-password', [
            'email' => 'sara@example.com',
            'reset_token' => $resetToken,
            'password' => 'NewPassword456',
            'password_confirmation' => 'NewPassword456',
        ])->assertOk();

        $this->postJson('/api/login', [
            'email' => 'sara@example.com',
            'password' => 'NewPassword456',
        ])->assertOk();

        $this->postJson('/api/login', [
            'email' => 'sara@example.com',
            'password' => 'Password123',
        ])->assertStatus(422);
    }

    public function test_wrong_code_is_rejected_and_attempts_increase(): void
    {
        $user = User::factory()->create(['email' => 'sara@example.com']);

        PasswordResetCode::create([
            'user_id' => $user->id,
            'email' => 'sara@example.com',
            'code_hash' => Hash::make('123456'),
            'expires_at' => now()->addMinutes(15),
        ]);

        $this->postJson('/api/verify-code', [
            'email' => 'sara@example.com',
            'code' => '000000',
        ])->assertStatus(422)->assertJsonValidationErrors('code');

        $this->assertSame(1, PasswordResetCode::first()->attempts);
    }

    public function test_reset_password_requires_verified_token(): void
    {
        User::factory()->create(['email' => 'sara@example.com']);

        $this->postJson('/api/reset-password', [
            'email' => 'sara@example.com',
            'reset_token' => str_repeat('a', 48),
            'password' => 'NewPassword456',
            'password_confirmation' => 'NewPassword456',
        ])->assertStatus(422)->assertJsonValidationErrors('reset_token');
    }

    public function test_expired_code_is_rejected(): void
    {
        $user = User::factory()->create(['email' => 'sara@example.com']);

        PasswordResetCode::create([
            'user_id' => $user->id,
            'email' => 'sara@example.com',
            'code_hash' => Hash::make('123456'),
            'expires_at' => now()->subMinute(),
        ]);

        $this->postJson('/api/verify-code', [
            'email' => 'sara@example.com',
            'code' => '123456',
        ])->assertStatus(422)->assertJsonValidationErrors('code');
    }
}
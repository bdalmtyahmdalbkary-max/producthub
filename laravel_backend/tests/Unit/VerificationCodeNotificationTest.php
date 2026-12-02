<?php

namespace Tests\Unit;

use App\Models\User;
use App\Notifications\VerificationCodeNotification;
use Illuminate\Notifications\Messages\MailMessage;
use Tests\TestCase;

class VerificationCodeNotificationTest extends TestCase
{
    public function test_mail_message_contains_the_code_and_expiry(): void
    {
        $user = new User(['name' => 'Sara Ali', 'email' => 'sara@example.com']);

        $notification = new VerificationCodeNotification('482913', 15);

        $this->assertSame(['mail'], $notification->via($user));

        $mail = $notification->toMail($user);

        $this->assertInstanceOf(MailMessage::class, $mail);
        $this->assertSame('ProductHub verification code', $mail->subject);

        $body = implode("\n", $mail->introLines);
        $this->assertStringContainsString('482913', $body);
        $this->assertStringContainsString('15 minutes', $body);
        $this->assertStringContainsString('Sara Ali', $mail->greeting);
    }

    public function test_array_payload_for_other_channels(): void
    {
        $user = new User(['name' => 'Sara Ali']);

        $this->assertSame(
            ['code' => '482913', 'expires_in_minutes' => 15],
            (new VerificationCodeNotification('482913', 15))->toArray($user)
        );
    }
}
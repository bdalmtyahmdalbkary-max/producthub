<?php

namespace App\Notifications;

use Illuminate\Bus\Queueable;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

class VerificationCodeNotification extends Notification
{
    use Queueable;

    public function __construct(
        public readonly string $code,
        public readonly int $expiresInMinutes = 15,
    ) {}

    /**
     * Mail only: this is a password-reset code.
     */
    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    public function toMail(object $notifiable): MailMessage
    {
        return (new MailMessage)
            ->subject('ProductHub verification code')
            ->greeting('Hello '.$notifiable->name.',')
            ->line('Use the following code to reset your ProductHub password:')
            ->line('**'.$this->code.'**')
            ->line("This code expires in {$this->expiresInMinutes} minutes.")
            ->line('If you did not request a password reset, you can ignore this email.');
    }

    public function toArray(object $notifiable): array
    {
        return [
            'code' => $this->code,
            'expires_in_minutes' => $this->expiresInMinutes,
        ];
    }
}
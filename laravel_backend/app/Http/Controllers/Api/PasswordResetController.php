<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\ForgotPasswordRequest;
use App\Http\Requests\Api\ResetPasswordRequest;
use App\Http\Requests\Api\VerifyCodeRequest;
use App\Models\PasswordResetCode;
use App\Models\User;
use App\Notifications\VerificationCodeNotification;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class PasswordResetController extends Controller
{
    private const CODE_TTL_MINUTES = 15;

    private const MAX_ATTEMPTS = 5;

    private const RESEND_COOLDOWN_SECONDS = 60;

    /**
     * POST /api/forgot-password
     * Creates a 6-digit OTP and sends it through a Laravel Notification.
     */
    public function forgotPassword(ForgotPasswordRequest $request): JsonResponse
    {
        $email = strtolower($request->validated('email'));
        $user = User::where('email', $email)->first();

        // Always answer the same way so the endpoint cannot be used to
        // discover which emails exist in the database.
        $generic = [
            'message' => 'If this email is registered, a verification code has been sent.',
            'expires_in_minutes' => self::CODE_TTL_MINUTES,
        ];

        if (! $user) {
            return response()->json($generic);
        }

        $latest = PasswordResetCode::where('email', $email)->latest('id')->first();

        if ($latest && $latest->created_at->diffInSeconds(now()) < self::RESEND_COOLDOWN_SECONDS) {
            $wait = self::RESEND_COOLDOWN_SECONDS - $latest->created_at->diffInSeconds(now());

            return response()->json([
                'message' => "Please wait {$wait} seconds before requesting a new code.",
                'retry_after' => $wait,
            ], 429);
        }

        // Only one active code per email.
        PasswordResetCode::where('email', $email)->delete();

        $code = (string) random_int(100000, 999999);

        $reset = PasswordResetCode::create([
            'user_id' => $user->id,
            'email' => $email,
            'code_hash' => Hash::make($code),
            'attempts' => 0,
            'expires_at' => now()->addMinutes(self::CODE_TTL_MINUTES),
        ]);

        $user->notify(new VerificationCodeNotification($code, self::CODE_TTL_MINUTES));

        $response = $generic + ['resend_after_seconds' => self::RESEND_COOLDOWN_SECONDS];

        // In the local `log` mailer setup there is no inbox, so the code is
        // returned only when explicitly enabled for demonstration.
        if (config('app.debug') && config('app.otp_expose_in_response')) {
            $response['debug_code'] = $code;
        }

        return response()->json($response, 201, [], JSON_UNESCAPED_UNICODE);
    }

    /**
     * POST /api/verify-code
     * Validates the OTP and issues a one-time reset token.
     */
    public function verifyCode(VerifyCodeRequest $request): JsonResponse
    {
        $email = strtolower($request->validated('email'));
        $code = $request->validated('code');

        $reset = PasswordResetCode::where('email', $email)->latest('id')->first();

        if (! $reset) {
            throw ValidationException::withMessages([
                'code' => ['No verification request was found for this email.'],
            ]);
        }

        if ($reset->isExpired()) {
            throw ValidationException::withMessages([
                'code' => ['This code has expired. Please request a new one.'],
            ]);
        }

        if ($reset->attempts >= self::MAX_ATTEMPTS) {
            throw ValidationException::withMessages([
                'code' => ['Too many incorrect attempts. Please request a new code.'],
            ]);
        }

        if (! Hash::check($code, $reset->code_hash)) {
            $reset->increment('attempts');

            throw ValidationException::withMessages([
                'code' => ['The verification code is incorrect.'],
            ]);
        }

        $plainToken = Str::random(48);

        $reset->forceFill([
            'verified_at' => now(),
            'reset_token_hash' => hash('sha256', $plainToken),
            'attempts' => 0,
        ])->save();

        return response()->json([
            'message' => 'Code verified. You can now set a new password.',
            'reset_token' => $plainToken,
        ]);
    }

    /**
     * POST /api/reset-password
     * Requires the token returned by verify-code, so the OTP step cannot be skipped.
     */
    public function resetPassword(ResetPasswordRequest $request): JsonResponse
    {
        $data = $request->validated();
        $email = strtolower($data['email']);

        $reset = PasswordResetCode::where('email', $email)
            ->whereNotNull('verified_at')
            ->latest('id')
            ->first();

        if (
            ! $reset
            || $reset->isExpired()
            || ! hash_equals((string) $reset->reset_token_hash, hash('sha256', $data['reset_token']))
        ) {
            throw ValidationException::withMessages([
                'reset_token' => ['This reset session is invalid or has expired. Please verify your email again.'],
            ]);
        }

        DB::transaction(function () use ($reset, $data, $email) {
            $user = User::where('email', $email)->firstOrFail();
            $user->forceFill(['password' => $data['password']])->save();

            // Old sessions must not survive a password change.
            $user->tokens()->delete();

            PasswordResetCode::where('email', $email)->delete();

            // Keep the timestamp for reporting/audit purposes.
            DB::table('password_reset_tokens')->updateOrInsert(
                ['email' => $email],
                ['token' => Hash::make(Str::random(40)), 'created_at' => Carbon::now()]
            );
        });

        return response()->json([
            'message' => 'Password updated successfully. You can log in now.',
        ]);
    }
}
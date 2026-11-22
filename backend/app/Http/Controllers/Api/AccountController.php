<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Facades\Storage;

class AccountController extends Controller
{
    public function forgot(Request $request)
    {
        $v = $request->validate(['email' => 'required|email:rfc|max:255']);
        try {
            Password::sendResetLink(['email' => strtolower(trim($v['email']))]);
        } catch (\Throwable $e) {
            report($e);
        }

        return response()->json(['message' => 'If an account exists, a reset link will be sent.']);
    }

    public function resend(Request $request)
    {
        if ($request->user()->hasVerifiedEmail()) {
            return response()->json(['message' => 'Email already verified.']);
        }
        try {
            $request->user()->sendEmailVerificationNotification();
        } catch (\Throwable $e) {
            report($e);

            return response()->json(['message' => 'Unable to send verification email.'], 503);
        }

        return response()->json(['message' => 'Verification email sent.']);
    }

    public function uploadPhoto(Request $request)
    {
        $request->validate(['photo' => 'required|image|mimes:jpg,jpeg,png,webp|max:5120']);
        $user = $request->user();
        $old = $user->profile_photo_path;
        $path = $request->file('photo')->store('profile-photos', 'local');
        if (! $path) {
            return response()->json(['message' => 'Upload failed.'], 500);
        }
        $user->profile_photo_path = $path;
        $user->save();
        if ($old) {
            Storage::disk('local')->delete($old);
        }

        return response()->json($user->fresh());
    }

    public function photo(Request $request)
    {
        $path = $request->user()->profile_photo_path;
        abort_unless($path && Storage::disk('local')->exists($path), 404);

        return Storage::disk('local')->response($path, null, ['Cache-Control' => 'private, no-store']);
    }
}

<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rules\Password;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function register(Request $request)
    {
        $request->merge(['email' => strtolower(trim((string) $request->input('email')))]);
        $data = $request->validate(['name' => 'required|string|max:150', 'student_id' => 'required|string|max:50|unique:users,student_id', 'email' => 'required|email:rfc|max:255|unique:users,email', 'password' => ['required', 'confirmed', Password::min(8)]]);
        $data['email'] = strtolower($data['email']);
        $user = User::create($data);

        $sent = true;
        try {
            $user->sendEmailVerificationNotification();
        } catch (\Throwable $e) {
            report($e);
            $sent = false;
        }

        return response()->json(['user' => $user, 'token' => $user->createToken('mobile')->plainTextToken, 'verification_sent' => $sent], 201);
    }

    public function login(Request $request)
    {
        $data = $request->validate(['email' => 'required|email', 'password' => 'required|string']);
        $user = User::where('email', strtolower($data['email']))->first();
        if (! $user || ! Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages(['email' => ['Invalid credentials.']]);
        }

        return response()->json(['user' => $user, 'token' => $user->createToken('mobile')->plainTextToken]);
    }

    public function me(Request $request)
    {
        return response()->json($request->user());
    }

    public function update(Request $request)
    {
        $data = $request->validate(['name' => 'sometimes|required|string|max:150', 'student_id' => 'sometimes|required|string|max:50|unique:users,student_id,'.$request->user()->id, 'locale' => 'sometimes|in:en,km']);
        $request->user()->update($data);

        return response()->json($request->user()->fresh());
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }
}

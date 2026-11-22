<?php

namespace Tests\Feature;

use App\Models\Claim;
use App\Models\Item;
use App\Models\User;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Auth\Notifications\VerifyEmail;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;
use Tests\TestCase;

class AccountAndAdminTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_sends_verification_and_protects_unverified_user(): void
    {
        Notification::fake();
        $response = $this->postJson('/api/v1/register', ['name' => 'Student', 'student_id' => 'ST-1', 'email' => 'student@example.com', 'password' => 'password123', 'password_confirmation' => 'password123'])->assertCreated()->assertJsonPath('user.student_id', 'ST-1')->assertJsonPath('verification_sent', true);
        $user = User::where('email', 'student@example.com')->firstOrFail();
        Notification::assertSentTo($user, VerifyEmail::class, function ($notification) use ($user) {
            $mail = $notification->toMail($user);

            return str_contains($mail->actionUrl, '/email/verify/');
        });
        $link = URL::temporarySignedRoute('verification.verify', now()->addMinutes(60), ['id' => $user->id, 'hash' => sha1($user->email)]);
        $this->withToken($response->json('token'))->getJson('/api/v1/reports')->assertForbidden();
        $this->get($link.'x')->assertForbidden();
        $this->get($link)->assertOk();
        $this->assertNotNull($user->fresh()->email_verified_at);
        $this->app['auth']->forgetGuards();
        $this->withToken($response->json('token'))->getJson('/api/v1/reports')->assertOk();
    }

    public function test_reset_email_and_one_time_password_reset_revokes_tokens(): void
    {
        Notification::fake();
        $user = User::factory()->create(['email' => 'user@example.com']);
        $old = $user->createToken('mobile');
        $this->postJson('/api/v1/forgot-password', ['email' => 'user@example.com'])->assertOk();
        $this->postJson('/api/v1/forgot-password', ['email' => 'missing@example.com'])->assertOk();
        $token = null;
        Notification::assertSentTo($user, ResetPassword::class, function ($notification) use (&$token) {
            $token = $notification->token;

            return true;
        });
        $this->post('/reset-password', ['token' => $token, 'email' => $user->email, 'password' => 'newpassword123', 'password_confirmation' => 'newpassword123'])->assertOk();
        $this->assertTrue(Hash::check('newpassword123', $user->fresh()->password));
        $this->assertCount(0, $user->tokens);
        $this->post('/reset-password', ['token' => $token, 'email' => $user->email, 'password' => 'anotherpass123', 'password_confirmation' => 'anotherpass123'])->assertSessionHasErrors('email');
    }

    public function test_profile_photo_is_private_and_hidden(): void
    {
        Storage::fake('local');
        $user = User::factory()->create();
        $other = User::factory()->create();
        $token = $user->createToken('mobile')->plainTextToken;
        $otherToken = $other->createToken('mobile')->plainTextToken;
        $response = $this->withToken($token)->postJson('/api/v1/me/photo', ['photo' => UploadedFile::fake()->image('avatar.jpg')])->assertOk()->assertJsonPath('has_photo', true)->assertJsonMissingPath('profile_photo_path');
        $this->withToken($token)->get('/api/v1/me/photo')->assertOk();
        $this->app['auth']->forgetGuards();
        $this->withToken($otherToken)->get('/api/v1/me/photo')->assertNotFound();
        $this->app['auth']->forgetGuards();
        $this->withoutToken()->getJson('/api/v1/me/photo')->assertUnauthorized();
    }

    public function test_admin_dashboard_requires_verified_admin_and_can_review(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $user = User::factory()->create();
        $unverified = User::factory()->unverified()->create(['role' => 'admin']);
        $item = new Item(['name' => 'Test keys', 'type' => 'found', 'category' => 'keys', 'location' => 'library', 'event_date' => '2025-01-01', 'description' => 'keys']);
        $item->user_id = $user->id;
        $item->save();
        $this->get('/admin')->assertRedirect('/admin/login');
        $this->actingAs($user)->get('/admin')->assertForbidden();
        $this->actingAs($unverified)->get('/admin')->assertForbidden();
        $this->actingAs($admin)->get('/admin')->assertOk()->assertSee('Test keys');
        $this->actingAs($admin)->post('/admin/reports/'.$item->id, ['status' => 'approved'])->assertRedirect();
        $this->assertDatabaseHas('items', ['id' => $item->id, 'review_status' => 'approved']);
    }

    public function test_admin_login_and_private_evidence_access(): void
    {
        Storage::fake('local');
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $other = User::factory()->create();
        $admin = User::factory()->create(['role' => 'admin', 'email' => 'admin@example.com', 'password' => 'password123']);
        $item = new Item(['name' => 'Wallet', 'type' => 'found', 'category' => 'accessories', 'location' => 'library', 'event_date' => '2025-01-01', 'description' => 'Wallet']);
        $item->user_id = $owner->id;
        $item->save();
        $claim = new Claim(['explanation' => 'Mine']);
        $claim->user_id = $claimant->id;
        $claim->item_id = $item->id;
        $claim->save();
        Storage::disk('local')->put('claim-evidence/test.txt', 'private');
        $evidence = $claim->evidence()->create(['path' => 'claim-evidence/test.txt']);
        $url = '/admin/claims/'.$claim->id.'/evidence/'.$evidence->id;
        $this->get($url)->assertRedirect('/admin/login');
        $this->actingAs($other)->get($url)->assertForbidden();
        $this->actingAs($admin)->get($url)->assertOk();
        $this->actingAs($admin)->post('/admin/claims/'.$claim->id, ['status' => 'rejected', 'message' => 'More details required'])->assertRedirect();
        $this->assertDatabaseHas('claims', ['id' => $claim->id, 'status' => 'rejected']);
        $this->post('/admin/logout')->assertRedirect('/admin/login');
        $this->post('/admin/login', ['email' => 'admin@example.com', 'password' => 'password123'])->assertRedirect('/admin');
        $this->get('/admin')->assertOk();
    }
}

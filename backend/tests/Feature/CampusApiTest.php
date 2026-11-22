<?php

namespace Tests\Feature;

use App\Models\Item;
use App\Models\User;
use App\Models\UserNotification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class CampusApiTest extends TestCase
{
    use RefreshDatabase;

    private function auth(User $user): array
    {
        $this->app['auth']->forgetGuards();

        return ['Authorization' => 'Bearer '.$user->createToken('test')->plainTextToken, 'Accept' => 'application/json'];
    }

    private function report(User $owner, string $status = 'approved'): Item
    {
        $i = new Item(['name' => 'Blue bag', 'type' => 'found', 'category' => 'bags', 'location' => 'library', 'event_date' => '2025-01-01', 'description' => 'A blue bag']);
        $i->user_id = $owner->id;
        $i->review_status = $status;
        $i->save();

        return $i;
    }

    public function test_registration_login_and_logout(): void
    {
        $response = $this->postJson('/api/v1/register', ['name' => 'Student', 'student_id' => 'S001', 'email' => 'Test@Example.com', 'password' => 'password123', 'password_confirmation' => 'password123'])->assertCreated()->assertJsonPath('user.email', 'test@example.com');
        $token = $response->json('token');
        $this->withToken($token)->getJson('/api/v1/me')->assertOk();
        $this->postJson('/api/v1/register', ['name' => 'Again', 'student_id' => 'S002', 'email' => 'TEST@example.com', 'password' => 'password123', 'password_confirmation' => 'password123'])->assertUnprocessable();
        $this->withToken($token)->postJson('/api/v1/logout')->assertNoContent();
        $this->app['auth']->forgetGuards();
        $this->withToken($token)->getJson('/api/v1/me')->assertUnauthorized();
        $this->postJson('/api/v1/login', ['email' => 'test@example.com', 'password' => 'password123'])->assertOk()->assertJsonStructure(['token', 'user']);
    }

    public function test_report_review_search_and_access_control(): void
    {
        Storage::fake('local');
        $owner = User::factory()->create();
        $other = User::factory()->create();
        $admin = User::factory()->create(['role' => 'admin']);
        $payload = ['name' => 'A blue bag', 'type' => 'found', 'category' => 'bags', 'location' => 'library', 'event_date' => '2025-01-01', 'description' => 'Found on campus'];
        $response = $this->postJson('/api/v1/reports', $payload, $this->auth($owner))->assertCreated()->assertJsonPath('review_status', 'pending');
        $id = $response->json('id');
        $this->getJson('/api/v1/items/'.$id)->assertNotFound();
        $this->getJson('/api/v1/reports/'.$id, $this->auth($other))->assertNotFound();
        $this->patchJson('/api/v1/admin/reports/'.$id, ['status' => 'approved'], $this->auth($other))->assertForbidden();
        $this->patchJson('/api/v1/admin/reports/'.$id, ['status' => 'approved'], $this->auth($admin))->assertOk();
        $this->getJson('/api/v1/items?q=blue&type=found&category=bags')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/notifications', $this->auth($owner))->assertOk()->assertJsonCount(1, 'data');
        $this->postJson('/api/v1/notifications/read-all', [], $this->auth($owner))->assertNoContent();
        $this->assertNotNull(UserNotification::first()->read_at);
    }

    public function test_private_evidence_and_competing_claims(): void
    {
        Storage::fake('local');
        $owner = User::factory()->create();
        $a = User::factory()->create();
        $b = User::factory()->create();
        $admin = User::factory()->create(['role' => 'admin']);
        $item = $this->report($owner);
        $first = $this->postJson('/api/v1/items/'.$item->id.'/claims', ['explanation' => 'Mine', 'evidence' => [UploadedFile::fake()->image('proof.png')]], $this->auth($a))->assertCreated();
        $claimId = $first->json('id');
        $evidenceId = $first->json('evidence.0.id');
        $this->getJson('/api/v1/claims/'.$claimId, $this->auth($b))->assertNotFound();
        $this->get('/api/v1/claims/'.$claimId.'/evidence/'.$evidenceId, $this->auth($b))->assertNotFound();
        $this->get('/api/v1/claims/'.$claimId.'/evidence/'.$evidenceId, $this->auth($a))->assertOk();
        $this->postJson('/api/v1/items/'.$item->id.'/claims', ['explanation' => 'Mine again'], $this->auth($a))->assertUnprocessable();
        $second = $this->postJson('/api/v1/items/'.$item->id.'/claims', ['explanation' => 'Mine too'], $this->auth($b))->assertCreated();
        $this->patchJson('/api/v1/admin/claims/'.$claimId, ['status' => 'approved'], $this->auth($admin))->assertOk();
        $this->assertDatabaseHas('items', ['id' => $item->id, 'item_status' => 'claimed']);
        $this->assertDatabaseHas('claims', ['id' => $second->json('id'), 'status' => 'rejected']);
        $this->postJson('/api/v1/admin/items/'.$item->id.'/return', [], $this->auth($admin))->assertOk()->assertJsonPath('item_status', 'returned');
        $this->postJson('/api/v1/items/'.$item->id.'/claims', ['explanation' => 'late'], $this->auth($b))->assertNotFound();
    }
}

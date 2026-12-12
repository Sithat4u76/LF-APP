<?php

namespace Tests\Feature;

use App\Models\Claim;
use App\Models\Item;
use App\Models\User;
use App\Models\UserNotification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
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

    public function test_fcm_tokens_are_registered_and_removed_only_by_their_owner(): void
    {
        $owner = User::factory()->create();
        $other = User::factory()->create();
        $token = 'test-device-token';

        $this->postJson('/api/v1/me/fcm-token', ['token' => $token, 'platform' => 'android'], $this->auth($owner))
            ->assertNoContent();
        $this->assertDatabaseHas('device_tokens', [
            'user_id' => $owner->id,
            'token_hash' => hash('sha256', $token),
            'platform' => 'android',
        ]);

        $this->deleteJson('/api/v1/me/fcm-token', ['token' => $token], $this->auth($other))
            ->assertNoContent();
        $this->assertDatabaseHas('device_tokens', ['user_id' => $owner->id, 'token_hash' => hash('sha256', $token)]);

        $this->deleteJson('/api/v1/me/fcm-token', ['token' => $token], $this->auth($owner))
            ->assertNoContent();
        $this->assertDatabaseMissing('device_tokens', ['token_hash' => hash('sha256', $token)]);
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

    public function test_staff_reviews_are_audited_and_flags_can_be_resolved(): void
    {
        $reporter = User::factory()->create();
        $staff = User::factory()->create(['role' => 'staff']);
        $flagger = User::factory()->create();
        $payload = ['name' => 'Campus keys', 'type' => 'found', 'category' => 'keys', 'location' => 'library', 'event_date' => '2025-01-01', 'description' => 'Keys near the library'];
        $this->getJson('/api/v1/lookups')
            ->assertOk()
            ->assertJsonFragment(['keys'])
            ->assertJsonFragment(['library']);
        $this->postJson('/api/v1/reports', $payload, $this->auth($reporter))->assertCreated();
        $item = Item::where('name', 'Campus keys')->firstOrFail();
        $this->patchJson('/api/v1/admin/reports/'.$item->id, ['status' => 'approved'], $this->auth($staff))
            ->assertOk()
            ->assertJsonPath('approved_by', $staff->id)
            ->assertJsonPath('category_id', $item->category_id);
        $this->assertDatabaseHas('items', ['id' => $item->id, 'reviewed_at' => $item->fresh()->reviewed_at]);
        $this->assertDatabaseHas('items', ['id' => $item->id, 'category_id' => $item->category_id, 'location_id' => $item->location_id]);

        $this->postJson('/api/v1/items/'.$item->id.'/flags', ['reason' => 'This item seems incorrect.'], $this->auth($flagger))->assertCreated();
        $flagId = (int) DB::table('post_flags')->value('id');
        $this->getJson('/api/v1/admin/flags', $this->auth($staff))->assertOk()->assertJsonPath('data.0.status', 'pending');
        $this->patchJson('/api/v1/admin/flags/'.$flagId, ['status' => 'resolved'], $this->auth($staff))
            ->assertOk()
            ->assertJsonPath('status', 'resolved')
            ->assertJsonPath('reviewed_by', $staff->id);
        $this->assertDatabaseHas('post_flags', ['id' => $flagId, 'reviewed_by' => $staff->id, 'status' => 'resolved']);
        $this->patchJson('/api/v1/admin/flags/'.$flagId, ['status' => 'dismissed'], $this->auth($staff))->assertUnprocessable();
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
        $this->get('/api/v1/claims/'.$claimId.'/evidence/'.$evidenceId, $this->auth($a))
            ->assertOk()
            ->assertHeader('Cache-Control', 'no-store, private');
        $this->postJson('/api/v1/items/'.$item->id.'/claims', ['explanation' => 'Mine again'], $this->auth($a))->assertUnprocessable();
        $second = $this->postJson('/api/v1/items/'.$item->id.'/claims', ['explanation' => 'Mine too'], $this->auth($b))->assertCreated();
        $this->getJson('/api/v1/claims/'.$second->json('id').'/evidence/'.$evidenceId, $this->auth($b))->assertNotFound();
        $this->patchJson('/api/v1/admin/claims/'.$claimId, ['status' => 'approved'], $this->auth($admin))->assertOk();
        $this->assertDatabaseHas('claims', ['id' => $claimId, 'reviewed_by' => $admin->id]);
        $this->assertNotNull(Claim::findOrFail($claimId)->reviewed_at);
        $this->assertDatabaseHas('items', ['id' => $item->id, 'item_status' => 'claimed']);
        $this->assertDatabaseHas('claims', ['id' => $second->json('id'), 'status' => 'rejected', 'reviewed_by' => $admin->id]);
        $this->postJson('/api/v1/admin/items/'.$item->id.'/return', [], $this->auth($admin))->assertOk()->assertJsonPath('item_status', 'returned');
        $this->postJson('/api/v1/items/'.$item->id.'/claims', ['explanation' => 'late'], $this->auth($b))->assertNotFound();
    }

    public function test_private_evidence_requires_authentication(): void
    {
        Storage::fake('local');
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->report($owner);
        $claim = $this->postJson('/api/v1/items/'.$item->id.'/claims', ['explanation' => 'Mine', 'evidence' => [UploadedFile::fake()->image('proof.png')]], $this->auth($claimant))->assertCreated();
        $evidenceId = $claim->json('evidence.0.id');
        $this->app['auth']->forgetGuards();
        $this->withoutToken()->getJson('/api/v1/claims/'.$claim->json('id').'/evidence/'.$evidenceId)->assertUnauthorized();
    }

    public function test_owner_can_delete_pending_report_and_search_matches_description(): void
    {
        Storage::fake('local');
        $owner = User::factory()->create();
        $other = User::factory()->create();

        $pending = $this->postJson('/api/v1/reports', [
            'name' => 'Red Umbrella',
            'type' => 'lost',
            'category' => 'other',
            'location' => 'library',
            'event_date' => '2025-01-01',
            'description' => 'Left near the quiet study room',
            'images' => [UploadedFile::fake()->image('umbrella.png')],
        ], $this->auth($owner))->assertCreated();

        $pendingId = $pending->json('id');
        $this->deleteJson('/api/v1/reports/'.$pendingId, [], $this->auth($other))->assertNotFound();
        $this->deleteJson('/api/v1/reports/'.$pendingId, [], $this->auth($owner))->assertNoContent();
        $this->assertDatabaseMissing('items', ['id' => $pendingId]);

        $approved = $this->report($owner, 'approved');
        $approved->description = 'Contains a special silver keychain';
        $approved->save();

        $this->deleteJson('/api/v1/reports/'.$approved->id, [], $this->auth($owner))->assertUnprocessable();
        $this->getJson('/api/v1/items?q=keychain')->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_telegram_admin_alerts_fire_for_reports_claims_and_flags(): void
    {
        Http::fake([
            'https://api.telegram.org/*' => Http::response(['ok' => true], 200),
        ]);
        config([
            'services.telegram.bot_token' => 'test-bot-token',
            'services.telegram.admin_chat_id' => '123456789',
        ]);

        $reporter = User::factory()->create(['name' => 'Sokha']);
        $claimant = User::factory()->create(['name' => 'Dara']);
        $admin = User::factory()->create(['role' => 'admin']);

        $created = $this->postJson('/api/v1/reports', [
            'name' => 'AirPods Pro',
            'type' => 'found',
            'category' => 'electronics',
            'location' => 'lab',
            'event_date' => '2025-01-01',
            'description' => 'Found in Lab 2',
        ], $this->auth($reporter))->assertCreated();

        $itemId = $created->json('id');
        $this->patchJson('/api/v1/admin/reports/'.$itemId, ['status' => 'approved'], $this->auth($admin))->assertOk();
        $this->postJson('/api/v1/items/'.$itemId.'/claims', ['explanation' => 'Has my engraving'], $this->auth($claimant))->assertCreated();
        $this->postJson('/api/v1/items/'.$itemId.'/flags', ['reason' => 'Duplicate listing'], $this->auth($claimant))->assertCreated();

        Http::assertSentCount(3);
        Http::assertSent(fn ($request) => str_contains($request->url(), 'bot'.'test-bot-token/sendMessage')
            && $request['chat_id'] === '123456789'
            && str_contains($request['text'], 'New FOUND Report'));
        Http::assertSent(fn ($request) => str_contains($request['text'], 'New Ownership Claim'));
        Http::assertSent(fn ($request) => str_contains($request['text'], 'Post Flagged'));
    }

    public function test_telegram_admin_bot_controls_reports_claims_returns_and_flags(): void
    {
        Http::fake([
            'https://api.telegram.org/*' => Http::response(['ok' => true], 200),
        ]);
        config([
            'services.telegram.bot_token' => 'test-bot-token',
            'services.telegram.admin_chat_id' => '999888777',
            'services.telegram.webhook_secret' => 'my-secret-token',
        ]);

        $admin = User::factory()->create(['role' => 'admin']);
        $reporter = User::factory()->create(['name' => 'Sokha']);
        $claimant = User::factory()->create(['name' => 'Dara']);

        $item = $this->report($reporter, 'pending');

        // Wrong webhook secret is rejected
        $this->postJson('/api/v1/telegram/webhook', ['message' => ['chat' => ['id' => 999888777], 'text' => '/stats']], [
            'X-Telegram-Bot-Api-Secret-Token' => 'wrong',
        ])->assertForbidden();

        $headers = ['X-Telegram-Bot-Api-Secret-Token' => 'my-secret-token'];

        // Unauthorized chat ID cannot approve
        $this->postJson('/api/v1/telegram/webhook', [
            'callback_query' => [
                'id' => 'cb-unauth',
                'data' => "report:approve:{$item->id}",
                'message' => ['message_id' => 10, 'chat' => ['id' => 111111], 'text' => 'Report'],
            ],
        ], $headers)->assertOk();
        $this->assertSame('pending', $item->fresh()->review_status);

        // Authorized admin approves report via Telegram button
        $this->postJson('/api/v1/telegram/webhook', [
            'callback_query' => [
                'id' => 'cb-report',
                'data' => "report:approve:{$item->id}",
                'message' => ['message_id' => 11, 'chat' => ['id' => 999888777], 'text' => 'New Report'],
            ],
        ], $headers)->assertOk();
        $this->assertSame('approved', $item->fresh()->review_status);
        $this->assertSame($admin->id, $item->fresh()->approved_by);

        // Create a claim & flag, then approve claim, mark item returned, and resolve flag via Telegram
        $claim = new Claim(['explanation' => 'My bag']);
        $claim->item_id = $item->id;
        $claim->user_id = $claimant->id;
        $claim->save();

        $flag = \App\Models\PostFlag::create([
            'item_id' => $item->id,
            'user_id' => $claimant->id,
            'reason' => 'Check this post',
        ]);

        $this->postJson('/api/v1/telegram/webhook', [
            'callback_query' => [
                'id' => 'cb-claim',
                'data' => "claim:approve:{$claim->id}",
                'message' => ['message_id' => 12, 'chat' => ['id' => 999888777], 'text' => 'New Claim'],
            ],
        ], $headers)->assertOk();
        $this->assertSame('approved', $claim->fresh()->status);
        $this->assertSame('claimed', $item->fresh()->item_status);

        $this->postJson('/api/v1/telegram/webhook', [
            'callback_query' => [
                'id' => 'cb-return',
                'data' => "return:item:{$item->id}",
                'message' => ['message_id' => 13, 'chat' => ['id' => 999888777], 'text' => 'Return Item'],
            ],
        ], $headers)->assertOk();
        $this->assertSame('returned', $item->fresh()->item_status);

        $this->postJson('/api/v1/telegram/webhook', [
            'callback_query' => [
                'id' => 'cb-flag',
                'data' => "flag:resolve:{$flag->id}",
                'message' => ['message_id' => 14, 'chat' => ['id' => 999888777], 'text' => 'Flagged'],
            ],
        ], $headers)->assertOk();
        $this->assertSame('resolved', $flag->fresh()->status);

        // /stats command responds to admin chat
        $this->postJson('/api/v1/telegram/webhook', [
            'message' => ['chat' => ['id' => 999888777], 'text' => '/stats'],
        ], $headers)->assertOk();

        Http::assertSent(fn ($request) => str_contains($request->url(), 'sendMessage')
            && str_contains((string) ($request['text'] ?? ''), 'NUBB Admin Queue Summary'));
    }
}

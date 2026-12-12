<?php

namespace Database\Seeders;

use App\Models\Claim;
use App\Models\Item;
use App\Models\PostFlag;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class DemoDataSeeder extends Seeder
{
    public function run(): void
    {
        $adminEmail = $this->required('admin.email');
        $reporterEmail = $this->required('users.reporter_email');
        $claimantEmail = $this->required('users.claimant_email');
        if (count(array_unique(array_map('strtolower', [$adminEmail, $reporterEmail, $claimantEmail]))) !== 3) {
            throw new RuntimeException('The admin, reporter, and claimant emails must be different.');
        }

        $adminPassword = $this->required('admin.password');
        $userPassword = $this->required('users.password');

        DB::transaction(function () use ($adminEmail, $reporterEmail, $claimantEmail, $adminPassword, $userPassword) {
            $admin = $this->seedUser(
                $adminEmail,
                $adminPassword,
                config('demo_seed.admin.name'),
                'admin',
                'STAFF-001',
            );
            $reporter = $this->seedUser($reporterEmail, $userPassword, 'Sokha Chan', 'user', 'NUBB-2026-0142');
            $claimant = $this->seedUser($claimantEmail, $userPassword, 'Dara Kem', 'user', 'NUBB-2026-0289');

            $airpods = $this->seedItem(
                $reporter,
                $admin,
                'Apple AirPods Pro (2nd Gen)',
                'found',
                'electronics',
                'lab',
                'White AirPods Pro in charging case found next to workstation 14 in the Computer Lab after the morning class.',
                'approved',
                1,
                'items/airpods-pro.jpg',
            );
            $this->seedItem(
                $claimant,
                $admin,
                'Apple 67W USB-C MacBook Charger',
                'lost',
                'electronics',
                'library',
                'White Apple USB-C power adapter with a 2-meter cable left plugged in near the second-floor study tables.',
                'approved',
                2,
                'items/macbook-charger.jpg',
            );
            $backpack = $this->seedItem(
                $reporter,
                $admin,
                'Nike Heritage Navy Backpack',
                'found',
                'bags',
                'classroom',
                'Navy blue Nike backpack left on a desk in Room B-204. Contains a pencil case and charger pouch inside.',
                'approved',
                1,
                'items/nike-backpack.jpg',
            );
            $this->seedItem(
                $reporter,
                $admin,
                'Honda Dream Motorcycle Keys',
                'found',
                'keys',
                'parking',
                'Honda motorcycle ignition key with a black fob and blue metal keyring found near the east student parking lot.',
                'approved',
                0,
                'items/honda-keys.jpg',
            );
            $this->seedItem(
                $reporter,
                $admin,
                'Casio Vintage Silver Watch',
                'found',
                'accessories',
                'cafeteria',
                'Silver stainless steel Casio digital wristwatch left on a table near the drinks counter in the Student Cafeteria.',
                'approved',
                2,
                'items/casio-watch.jpg',
            );
            $this->seedItem(
                $claimant,
                $admin,
                'Brown Leather Bifold Wallet',
                'lost',
                'accessories',
                'mainBuilding',
                'Dark brown leather wallet lost somewhere between the Main Building lobby and the student services desk.',
                'approved',
                3,
                'items/leather-wallet.jpg',
            );
            $this->seedItem(
                $reporter,
                $admin,
                'Calculus Early Transcendentals Textbook',
                'found',
                'books',
                'library',
                'Hardcover Stewart Calculus textbook with handwritten sticky notes and a blue spiral notebook tucked inside.',
                'approved',
                3,
                'items/calculus-book.jpg',
            );
            $this->seedItem(
                $reporter,
                $admin,
                'NUBB Student ID Card & Lanyard',
                'found',
                'documents',
                'mainBuilding',
                'University student ID card in a clear holder with a navy NUBB lanyard found on the stairs of the Main Building.',
                'approved',
                1,
                null,
            );
            $this->seedItem(
                $reporter,
                $admin,
                'Stanley 40oz Matte Black Tumbler',
                'found',
                'other',
                'cafeteria',
                'Matte black insulated Stanley tumbler with handle and reusable straw left near the cafeteria entrance.',
                'pending',
                0,
                'items/stanley-tumbler.jpg',
            );

            $claim = Claim::where('item_id', $airpods->id)->where('user_id', $claimant->id)->first() ?? new Claim;
            $claim->item_id = $airpods->id;
            $claim->user_id = $claimant->id;
            $claim->explanation = 'The AirPods case has my initials engraved near the hinge and pairs automatically to my iPhone as "Dara\'s AirPods".';
            $claim->additional_details = 'I can show the serial number in my Apple Find My app at pickup.';
            $claim->status = 'pending';
            $claim->save();

            $flag = PostFlag::where('item_id', $backpack->id)->where('user_id', $claimant->id)->first() ?? new PostFlag;
            $flag->item_id = $backpack->id;
            $flag->user_id = $claimant->id;
            $flag->reason = 'Please verify whether this backpack was already turned in to the student affairs office.';
            $flag->status = 'pending';
            $flag->reviewed_by = null;
            $flag->reviewed_at = null;
            $flag->save();
        });
    }

    private function seedUser(string $email, string $password, string $name, string $role, string $studentId): User
    {
        if (! filter_var($email, FILTER_VALIDATE_EMAIL)) {
            throw new RuntimeException('Seeder requires valid account email configuration.');
        }

        $user = User::where('email', strtolower($email))->first();
        if ($user !== null) {
            if ($user->role !== $role) {
                throw new RuntimeException("Configured seed email already belongs to a different role: {$email}.");
            }
            if (! $user->hasVerifiedEmail()) {
                throw new RuntimeException("Configured seed email belongs to an unverified account: {$email}.");
            }

            return $user;
        }

        $user = new User;
        $user->name = $name;
        $user->student_id = $studentId;
        $user->email = strtolower($email);
        $user->email_verified_at = now();
        $user->password = Hash::make($password);
        $user->role = $role;
        $user->locale = 'en';
        $user->save();

        return $user;
    }

    private function required(string $key): string
    {
        $value = config('demo_seed.'.$key);
        if (! is_string($value) || trim($value) === '' || strlen($value) < 16) {
            throw new RuntimeException("Set a non-empty 16+ character value for the seeder configuration: {$key}.");
        }

        return $value;
    }

    private function seedItem(
        User $reporter,
        User $admin,
        string $name,
        string $type,
        string $category,
        string $location,
        string $description,
        string $reviewStatus,
        int $daysAgo,
        ?string $imagePath,
    ): Item {
        $item = Item::firstOrNew(['user_id' => $reporter->id, 'name' => $name]);
        $item->user_id = $reporter->id;
        $item->type = $type;
        $item->category = $category;
        $item->location = $location;
        $item->event_date = today()->subDays($daysAgo);
        $item->description = $description;
        $item->review_status = $reviewStatus;
        $item->item_status = 'available';
        $item->approved_by = $reviewStatus === 'approved' ? $admin->id : null;
        $item->reviewed_at = $reviewStatus === 'approved' ? now() : null;
        $item->save();

        if ($imagePath !== null && Storage::disk('local')->exists($imagePath)) {
            $item->images()->firstOrCreate(['path' => $imagePath]);
        }

        return $item;
    }
}

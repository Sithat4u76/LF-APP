# Database ER Diagram

This diagram reflects the Laravel migrations in `backend/database/migrations`.

```mermaid
erDiagram
    USERS {
        bigint id PK
        string name
        string email UK
        timestamp email_verified_at
        string password
        string remember_token
        string student_id UK
        string role
        string locale
        string profile_photo_path
        timestamp created_at
        timestamp updated_at
    }

    ITEMS {
        bigint id PK
        bigint user_id FK
        bigint category_id FK
        bigint location_id FK
        bigint approved_by FK
        string name
        string type
        string category
        string location
        date event_date
        text description
        string review_status
        string item_status
        text review_message
        timestamp reviewed_at
        timestamp created_at
        timestamp updated_at
    }

    CATEGORIES {
        bigint id PK
        string slug UK
        string name
        timestamp created_at
        timestamp updated_at
    }

    LOCATIONS {
        bigint id PK
        string slug UK
        string name
        timestamp created_at
        timestamp updated_at
    }

    ITEM_IMAGES {
        bigint id PK
        bigint item_id FK
        string path
        timestamp created_at
        timestamp updated_at
    }

    CLAIMS {
        bigint id PK
        bigint item_id FK
        bigint user_id FK
        text explanation
        text additional_details
        string status
        bigint reviewed_by FK
        timestamp reviewed_at
        text review_message
        timestamp created_at
        timestamp updated_at
    }

    CLAIM_EVIDENCE {
        bigint id PK
        bigint claim_id FK
        string path
        timestamp created_at
        timestamp updated_at
    }

    USER_NOTIFICATIONS {
        bigint id PK
        bigint user_id FK
        string type
        string message
        timestamp read_at
        timestamp created_at
        timestamp updated_at
    }

    POST_FLAGS {
        bigint id PK
        bigint user_id FK
        bigint item_id FK
        string reason
        string status
        bigint reviewed_by FK
        timestamp reviewed_at
        timestamp created_at
        timestamp updated_at
    }

    PASSWORD_RESET_TOKENS {
        string email PK
        string token
        timestamp created_at
    }

    SESSIONS {
        string id PK
        bigint user_id
        string ip_address
        text user_agent
        longtext payload
        int last_activity
    }

    PERSONAL_ACCESS_TOKENS {
        bigint id PK
        string tokenable_type
        bigint tokenable_id
        text name
        string token UK
        text abilities
        timestamp last_used_at
        timestamp expires_at
        timestamp created_at
        timestamp updated_at
    }

    CACHE {
        string key PK
        mediumtext value
        bigint expiration
    }

    CACHE_LOCKS {
        string key PK
        string owner
        bigint expiration
    }

    JOBS {
        bigint id PK
        string queue
        longtext payload
        smallint attempts
        int reserved_at
        int available_at
        int created_at
    }

    JOB_BATCHES {
        string id PK
        string name
        int total_jobs
        int pending_jobs
        int failed_jobs
        longtext failed_job_ids
        mediumtext options
        int cancelled_at
        int created_at
        int finished_at
    }

    FAILED_JOBS {
        bigint id PK
        string uuid UK
        string connection
        string queue
        longtext payload
        longtext exception
        timestamp failed_at
    }

    USERS ||--o{ ITEMS : reports
    USERS o|--o{ ITEMS : approves
    CATEGORIES ||--o{ ITEMS : classifies
    LOCATIONS ||--o{ ITEMS : locates
    USERS ||--o{ CLAIMS : submits
    USERS o|--o{ CLAIMS : reviews
    ITEMS ||--o{ ITEM_IMAGES : has
    ITEMS ||--o{ CLAIMS : receives
    CLAIMS ||--o{ CLAIM_EVIDENCE : includes
    USERS ||--o{ USER_NOTIFICATIONS : receives
    USERS ||--o{ POST_FLAGS : creates
    USERS o|--o{ POST_FLAGS : reviews
    ITEMS ||--o{ POST_FLAGS : receives
```

## Relationship notes

- Foreign-key child rows are deleted when their parent is deleted, as configured by the migrations.
- Item category and location slugs remain in the API-compatible `category` and `location` columns; `category_id` and `location_id` reference their normalized lookup records.
- `approved_by`, `reviewed_by`, and `reviewed_at` record moderation decisions. The reviewer foreign keys are nullable and become null if the reviewer account is deleted.
- Flag status is `pending`, `resolved`, or `dismissed`; only pending flags can be reviewed.
- Claim evidence files are stored on Laravel's private `local` disk and served only through ownership-checked or reviewer-authorized routes.
- `SESSIONS.user_id` is nullable and indexed, but the migration does not declare it as a foreign key.
- `PERSONAL_ACCESS_TOKENS.tokenable_type` and `tokenable_id` form a polymorphic association; they can belong to a user or another tokenable model.
- Password reset tokens are keyed by email and are not linked by a declared foreign key.
- Cache and queue tables are Laravel infrastructure tables, not part of the lost-and-found domain.
- Laravel also creates a `migrations` bookkeeping table when migrations are run; it is omitted here.

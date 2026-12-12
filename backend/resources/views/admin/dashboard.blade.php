@extends('admin.layout')
@section('title', 'Review dashboard')
@section('content')
<style>
    .dashboard-hero {
        position: relative;
        overflow: hidden;
        display: flex;
        align-items: flex-end;
        justify-content: space-between;
        gap: 24px;
        min-height: 220px;
        margin-bottom: 22px;
        padding: clamp(24px, 5vw, 42px);
        border: 1px solid rgba(255,255,255,.2);
        border-radius: 28px;
        color: #fff;
        background:
            radial-gradient(circle at 82% 24%, rgba(255,255,255,.19), transparent 16rem),
            linear-gradient(120deg, #253c9e 0%, #4263eb 54%, #738bff 100%);
        box-shadow: 0 22px 50px rgba(48, 73, 177, .2);
        isolation: isolate;
        animation: rise-in .52s both;
    }
    .dashboard-hero::before, .dashboard-hero::after {
        position: absolute;
        z-index: -1;
        content: "";
        border: 1px solid rgba(255,255,255,.17);
        border-radius: 50%;
        pointer-events: none;
    }
    .dashboard-hero::before { width: 290px; height: 290px; right: 7%; top: -150px; background: rgba(255,255,255,.07); }
    .dashboard-hero::after { width: 190px; height: 190px; right: 19%; bottom: -132px; background: rgba(255,255,255,.055); }
    .hero-copy { max-width: 700px; }
    .hero-kicker { display: inline-flex; align-items: center; gap: 8px; margin-bottom: 14px; color: #dce5ff; font-size: 11px; font-weight: 800; letter-spacing: .14em; text-transform: uppercase; }
    .hero-kicker::before { width: 7px; height: 7px; border-radius: 50%; background: #75efd0; box-shadow: 0 0 0 5px rgba(117,239,208,.16); content: ""; }
    .dashboard-hero h1 { margin: 0 0 10px; font-size: clamp(31px, 4vw, 44px); letter-spacing: -.055em; }
    .dashboard-hero p { max-width: 600px; margin: 0; color: rgba(241,245,255,.82); font-size: 14px; }
    .hero-date { flex: 0 0 auto; padding: 11px 15px; border: 1px solid rgba(255,255,255,.22); border-radius: 14px; color: #f1f4ff; background: rgba(255,255,255,.1); backdrop-filter: blur(12px); font-size: 12px; font-weight: 700; }
    .stats-grid { display: grid; grid-template-columns: repeat(4, minmax(0,1fr)); gap: 14px; margin: 0 0 21px; }
    .stat-card {
        --accent: #4263eb;
        position: relative;
        overflow: hidden;
        display: flex;
        align-items: center;
        gap: 14px;
        min-height: 104px;
        padding: 18px;
        border: 1px solid var(--line);
        border-radius: 19px;
        background: rgba(255,255,255,.92);
        box-shadow: 0 8px 22px rgba(32,49,91,.04);
        animation: rise-in .48s both;
        animation-delay: var(--delay, 0ms);
        transition: transform .24s ease, box-shadow .24s ease;
    }
    .stat-card::after { position: absolute; width: 90px; height: 90px; right: -40px; top: -42px; border-radius: 50%; background: var(--accent); opacity: .06; content: ""; }
    .stat-icon { flex: 0 0 44px; width: 44px; height: 44px; display: grid; place-items: center; border-radius: 14px; color: var(--accent); background: color-mix(in srgb, var(--accent) 10%, white); }
    .stat-icon svg { width: 21px; height: 21px; }
    .stat-number { display: block; color: var(--ink); font-size: 25px; font-weight: 800; line-height: 1; letter-spacing: -.04em; }
    .stat-label { display: block; margin-top: 6px; color: var(--muted); font-size: 12px; font-weight: 650; }
    .dashboard-nav { position: sticky; z-index: 10; top: 82px; display: flex; gap: 7px; overflow-x: auto; margin: 0 0 27px; padding: 9px; border: 1px solid rgba(231,235,243,.9); border-radius: 16px; background: rgba(255,255,255,.82); box-shadow: 0 8px 20px rgba(32,49,91,.04); backdrop-filter: blur(14px); scrollbar-width: none; }
    .dashboard-nav::-webkit-scrollbar { display: none; }
    .dashboard-nav a { flex: 0 0 auto; padding: 8px 12px; border-radius: 10px; color: #586681; font-size: 12px; font-weight: 750; transition: background .2s ease, color .2s ease, transform .2s ease; }
    .dashboard-nav a:hover { color: var(--blue-dark); background: #eef2ff; transform: translateY(-1px); }
    .review-section { scroll-margin-top: 145px; margin-top: 32px; }
    .section-heading { display: flex; align-items: center; justify-content: space-between; gap: 14px; margin: 0 2px 12px; }
    .section-title { display: flex; align-items: center; gap: 10px; }
    .section-symbol { width: 34px; height: 34px; display: grid; place-items: center; border: 1px solid #e6eaff; border-radius: 11px; color: var(--blue); background: #f0f3ff; }
    .section-symbol svg { width: 17px; height: 17px; }
    .section-count { min-width: 29px; text-align: center; }
    .review-card { --delay: 0ms; animation-delay: var(--delay); }
    .review-head { display: flex; align-items: flex-start; justify-content: space-between; gap: 12px; }
    .review-meta { display: flex; flex-wrap: wrap; gap: 6px 10px; margin: 0; color: var(--muted); font-size: 12px; }
    .review-meta span + span::before { margin-right: 10px; color: #b6bfd0; content: "·"; }
    .review-copy { margin: 14px 0 0; color: #495772; white-space: pre-line; overflow-wrap: anywhere; }
    .review-form { padding: 16px; border: 1px solid #edf0f7; border-radius: 16px; background: #f9faff; }
    .review-form .actions { margin-top: 11px; }
    .review-form button { flex: 1 1 120px; }
    .empty-state { display: flex; align-items: center; gap: 13px; padding: 18px 20px; border: 1px dashed #dce3f0; border-radius: 17px; color: var(--muted); background: rgba(255,255,255,.58); font-size: 13px; }
    .empty-icon { width: 38px; height: 38px; flex: 0 0 38px; display: grid; place-items: center; border-radius: 13px; color: var(--mint); background: #eaf9f4; font-weight: 900; }
    .return-card, .flag-card { display: flex; align-items: center; justify-content: space-between; gap: 18px; }
    .flag-actions { display: flex; flex-wrap: wrap; gap: 8px; }
    .return-card form { margin: 0; }
    .flag-reason { margin: 8px 0 5px; color: #495772; overflow-wrap: anywhere; }
    .flag-date { color: var(--muted); font-size: 12px; }
    @media (hover: hover) and (prefers-reduced-motion: no-preference) {
        .stat-card:hover { transform: perspective(800px) translateY(-4px) rotateX(1deg); box-shadow: 0 16px 32px rgba(32,49,91,.1); }
    }
    @media (max-width: 820px) {
        .stats-grid { grid-template-columns: repeat(2, minmax(0,1fr)); }
        .dashboard-hero { align-items: flex-start; flex-direction: column; min-height: 0; }
        .hero-date { align-self: flex-start; }
        .dashboard-nav { top: 72px; }
    }
    @media (max-width: 560px) {
        .stats-grid { gap: 9px; }
        .stat-card { min-height: 88px; gap: 10px; padding: 13px; border-radius: 16px; }
        .stat-icon { width: 38px; height: 38px; flex-basis: 38px; border-radius: 12px; }
        .stat-number { font-size: 22px; }
        .grid { grid-template-columns: minmax(0,1fr); }
        .return-card, .flag-card { align-items: flex-start; flex-direction: column; }
        .review-card { padding: 17px; }
        .dashboard-nav { margin-bottom: 22px; }
    }
    @media (prefers-reduced-motion: reduce) {
        .dashboard-hero, .stat-card, .review-card { animation: none; }
    }
</style>

<section class="dashboard-hero" aria-labelledby="dashboard-title">
    <div class="hero-copy">
        <span class="hero-kicker">Campus operations</span>
        <h1 id="dashboard-title">Review dashboard</h1>
        <p>Keep campus lost and found moving. Review reports, verify ownership claims, and close the loop on returned items.</p>
    </div>
    <div class="hero-date">{{ now()->format('l, F j') }}</div>
</section>

<div class="stats-grid" aria-label="Review queue summary">
    <a class="stat-card" href="#reports" style="--accent:#4263eb;--delay:40ms">
        <span class="stat-icon" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none"><path d="M7 3.75h7l4 4v12.5H7a2 2 0 0 1-2-2v-12.5a2 2 0 0 1 2-2Z" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round"/><path d="M14 4v4h4M8.5 12h7M8.5 15.5h7" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/></svg></span>
        <span><strong class="stat-number">{{ $reports->total() }}</strong><span class="stat-label">Pending reports</span></span>
    </a>
    <a class="stat-card" href="#claims" style="--accent:#8a5ae8;--delay:90ms">
        <span class="stat-icon" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none"><path d="M12 3.5 19 7v5c0 4.3-2.8 7.3-7 9-4.2-1.7-7-4.7-7-9V7l7-3.5Z" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round"/><path d="m9 12 2 2 4-4" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg></span>
        <span><strong class="stat-number">{{ $claims->total() }}</strong><span class="stat-label">Pending claims</span></span>
    </a>
    <a class="stat-card" href="#returns" style="--accent:#16a785;--delay:140ms">
        <span class="stat-icon" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none"><path d="M4.5 8.5 12 4l7.5 4.5v8L12 21l-7.5-4.5v-8Z" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round"/><path d="m8.5 12 2.2 2.2 4.8-5" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg></span>
        <span><strong class="stat-number">{{ $returns->total() }}</strong><span class="stat-label">Ready for return</span></span>
    </a>
    <a class="stat-card" href="#flags" style="--accent:#e58a32;--delay:190ms">
        <span class="stat-icon" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none"><path d="M5 21V4m0 1c5-4 9 4 14 0v10c-5 4-9-4-14 0" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg></span>
        <span><strong class="stat-number">{{ $flags->total() }}</strong><span class="stat-label">Flagged posts</span></span>
    </a>
</div>

<nav class="dashboard-nav" aria-label="Dashboard sections">
    <a href="#reports">Reports <span aria-hidden="true">·</span> {{ $reports->total() }}</a>
    <a href="#claims">Claims <span aria-hidden="true">·</span> {{ $claims->total() }}</a>
    <a href="#returns">Returns <span aria-hidden="true">·</span> {{ $returns->total() }}</a>
    <a href="#flags">Flags <span aria-hidden="true">·</span> {{ $flags->total() }}</a>
</nav>

<section class="review-section" id="reports" aria-labelledby="reports-title">
    <div class="section-heading">
        <div class="section-title">
            <span class="section-symbol" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none"><path d="M7 3.75h7l4 4v12.5H7a2 2 0 0 1-2-2v-12.5a2 2 0 0 1 2-2Z" stroke="currentColor" stroke-width="1.7"/><path d="M8.5 12h7M8.5 15.5h7" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/></svg></span>
            <h2 id="reports-title">Pending reports</h2>
        </div>
        <span class="badge section-count">{{ $reports->total() }}</span>
    </div>
    @forelse($reports as $item)
        <article class="card review-card" style="--delay:{{ min($loop->index * 45, 270) }}ms">
            <div class="grid">
                <div>
                    <div class="review-head">
                        <div>
                            <h3>{{ $item->name }} <span class="badge">{{ ucfirst($item->type) }}</span></h3>
                            <p class="review-meta"><span>{{ $item->user->name }}</span><span>{{ $item->location }}</span><span>{{ $item->event_date->format('Y-m-d') }}</span></p>
                        </div>
                    </div>
                    <p class="review-copy">{{ $item->description }}</p>
                    @if($item->images->isNotEmpty())
                        <div class="photos">
                            @foreach($item->images as $image)
                                <a href="{{ route('admin.image', [$item, $image]) }}" target="_blank" rel="noopener"><img src="{{ route('admin.image', [$item, $image]) }}" alt="Report photo"></a>
                            @endforeach
                        </div>
                    @endif
                </div>
                <form class="review-form" method="post" action="{{ route('admin.reports.review', $item) }}">
                    @csrf
                    <label for="report-{{ $item->id }}">Review message <span class="muted">(optional)</span></label>
                    <textarea id="report-{{ $item->id }}" name="message" maxlength="1000" placeholder="Add a note for the student…"></textarea>
                    <div class="actions">
                        <button type="submit" name="status" value="approved">Approve report</button>
                        <button class="reject" type="submit" name="status" value="rejected">Reject</button>
                    </div>
                </form>
            </div>
        </article>
    @empty
        <div class="empty-state"><span class="empty-icon" aria-hidden="true">✓</span><span>All caught up — no reports are awaiting review.</span></div>
    @endforelse
    <div class="pager">
        @if($reports->previousPageUrl())<a href="{{ $reports->appends(request()->except('reports_page'))->previousPageUrl() }}#reports">← Previous reports</a>@else<span></span>@endif
        @if($reports->hasMorePages())<a href="{{ $reports->appends(request()->except('reports_page'))->nextPageUrl() }}#reports">Next reports →</a>@endif
    </div>
</section>

<section class="review-section" id="claims" aria-labelledby="claims-title">
    <div class="section-heading">
        <div class="section-title">
            <span class="section-symbol" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none"><path d="M12 3.5 19 7v5c0 4.3-2.8 7.3-7 9-4.2-1.7-7-4.7-7-9V7l7-3.5Z" stroke="currentColor" stroke-width="1.7"/><path d="m9 12 2 2 4-4" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/></svg></span>
            <h2 id="claims-title">Ownership claims</h2>
        </div>
        <span class="badge section-count">{{ $claims->total() }}</span>
    </div>
    @forelse($claims as $claim)
        <article class="card review-card" style="--delay:{{ min($loop->index * 45, 270) }}ms">
            <div class="grid">
                <div>
                    <h3>{{ $claim->item->name }}</h3>
                    <p class="review-meta"><span>Claimed by {{ $claim->user->name }}</span><span>{{ $claim->created_at->format('Y-m-d') }}</span></p>
                    <p class="review-copy"><strong>Ownership explanation</strong><br>{{ $claim->explanation }}</p>
                    @if($claim->additional_details)<p class="review-copy">{{ $claim->additional_details }}</p>@endif
                    @if($claim->evidence->isNotEmpty())
                        <div class="actions">
                            @foreach($claim->evidence as $evidence)
                                <a class="button" href="{{ route('admin.evidence', [$claim, $evidence]) }}">Download private evidence {{ $loop->iteration }}</a>
                            @endforeach
                        </div>
                    @endif
                </div>
                <form class="review-form" method="post" action="{{ route('admin.claims.review', $claim) }}">
                    @csrf
                    <label for="claim-{{ $claim->id }}">Review message <span class="muted">(required if rejected)</span></label>
                    <textarea id="claim-{{ $claim->id }}" name="message" maxlength="1000" placeholder="Explain your decision…"></textarea>
                    <div class="actions">
                        <button type="submit" name="status" value="approved">Approve claim</button>
                        <button class="reject" type="submit" name="status" value="rejected">Reject</button>
                    </div>
                </form>
            </div>
        </article>
    @empty
        <div class="empty-state"><span class="empty-icon" aria-hidden="true">✓</span><span>No ownership claims need your review right now.</span></div>
    @endforelse
    <div class="pager">
        @if($claims->previousPageUrl())<a href="{{ $claims->appends(request()->except('claims_page'))->previousPageUrl() }}#claims">← Previous claims</a>@else<span></span>@endif
        @if($claims->hasMorePages())<a href="{{ $claims->appends(request()->except('claims_page'))->nextPageUrl() }}#claims">Next claims →</a>@endif
    </div>
</section>

<section class="review-section" id="returns" aria-labelledby="returns-title">
    <div class="section-heading">
        <div class="section-title">
            <span class="section-symbol" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none"><path d="m4.5 8.5 7.5-4.5 7.5 4.5v8L12 21l-7.5-4.5v-8Z" stroke="currentColor" stroke-width="1.7"/><path d="m8.5 12 2.2 2.2 4.8-5" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/></svg></span>
            <h2 id="returns-title">Ready for return</h2>
        </div>
        <span class="badge section-count">{{ $returns->total() }}</span>
    </div>
    @forelse($returns as $item)
        <article class="card return-card review-card" style="--delay:{{ min($loop->index * 45, 270) }}ms">
            <div><h3>{{ $item->name }}</h3><p class="review-meta"><span>Reported by {{ $item->user->name }}</span></p></div>
            <form method="post" action="{{ route('admin.items.return', $item) }}">
                @csrf
                <button type="submit">Mark returned</button>
            </form>
        </article>
    @empty
        <div class="empty-state"><span class="empty-icon" aria-hidden="true">✓</span><span>No claimed items are waiting to be returned.</span></div>
    @endforelse
    <div class="pager">
        @if($returns->previousPageUrl())<a href="{{ $returns->appends(request()->except('returns_page'))->previousPageUrl() }}#returns">← Previous returns</a>@else<span></span>@endif
        @if($returns->hasMorePages())<a href="{{ $returns->appends(request()->except('returns_page'))->nextPageUrl() }}#returns">Next returns →</a>@endif
    </div>
</section>

<section class="review-section" id="flags" aria-labelledby="flags-title">
    <div class="section-heading">
        <div class="section-title">
            <span class="section-symbol" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none"><path d="M5 21V4m0 1c5-4 9 4 14 0v10c-5 4-9-4-14 0" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg></span>
            <h2 id="flags-title">Flagged posts</h2>
        </div>
        <span class="badge section-count">{{ $flags->total() }}</span>
    </div>
    @forelse($flags as $flag)
        <article class="card flag-card review-card" style="--delay:{{ min($loop->index * 45, 270) }}ms">
            <div>
                <h3>{{ $flag->item->name }} <span class="badge">{{ ucfirst($flag->status) }}</span></h3>
                <p class="review-meta"><span>Reported by {{ $flag->user->name }}</span></p>
                <p class="flag-reason">{{ $flag->reason }}</p>
                <time class="flag-date">{{ $flag->created_at->format('Y-m-d H:i') }}</time>
                @if($flag->reviewer)
                    <p class="flag-date">Reviewed by {{ $flag->reviewer->name }} on {{ $flag->reviewed_at->format('Y-m-d H:i') }}</p>
                @endif
            </div>
            @if($flag->status === 'pending')
                <form class="flag-actions" method="post" action="{{ route('admin.flags.review', $flag) }}">
                    @csrf
                    <button type="submit" name="status" value="resolved">Resolve</button>
                    <button class="reject" type="submit" name="status" value="dismissed">Dismiss</button>
                </form>
            @endif
        </article>
    @empty
        <div class="empty-state"><span class="empty-icon" aria-hidden="true">✓</span><span>No posts have been flagged.</span></div>
    @endforelse
    <div class="pager">
        @if($flags->previousPageUrl())<a href="{{ $flags->appends(request()->except('flags_page'))->previousPageUrl() }}#flags">← Previous flags</a>@else<span></span>@endif
        @if($flags->hasMorePages())<a href="{{ $flags->appends(request()->except('flags_page'))->nextPageUrl() }}#flags">Next flags →</a>@endif
    </div>
</section>
@endsection

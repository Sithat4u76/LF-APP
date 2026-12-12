<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#f5f7fc">
    <title>@yield('title', 'NUBB Admin')</title>
    <style>
        :root {
            color-scheme: light;
            --ink: #17233c;
            --muted: #71809a;
            --line: #e7ebf3;
            --paper: #fff;
            --canvas: #f5f7fc;
            --blue: #4263eb;
            --blue-dark: #2947c7;
            --mint: #16a785;
            --red: #d84a64;
            --shadow: 0 16px 42px rgba(32, 49, 91, .075);
        }
        * { box-sizing: border-box; }
        html { scroll-behavior: smooth; scroll-padding-top: 92px; }
        body {
            min-height: 100vh;
            margin: 0;
            color: var(--ink);
            background:
                radial-gradient(ellipse at 86% 0%, rgba(119, 147, 255, .12), transparent 34rem),
                radial-gradient(ellipse at 2% 28%, rgba(100, 207, 183, .08), transparent 27rem),
                var(--canvas);
            font: 15px/1.55 Inter, ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
            -webkit-font-smoothing: antialiased;
        }
        a { color: var(--blue-dark); text-decoration: none; }
        a:hover { color: var(--blue); }
        button, input, textarea { font: inherit; }
        button, .button {
            min-height: 42px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
            border: 1px solid transparent;
            border-radius: 12px;
            padding: 9px 15px;
            color: #fff;
            background: linear-gradient(135deg, #5276ff, #3656db);
            box-shadow: 0 7px 16px rgba(66, 99, 235, .2);
            cursor: pointer;
            font-weight: 700;
            transition: transform .2s ease, box-shadow .2s ease, background .2s ease;
        }
        button:hover, .button:hover { color: #fff; transform: translateY(-2px); box-shadow: 0 10px 22px rgba(66, 99, 235, .26); }
        button:active, .button:active { transform: translateY(0) scale(.98); }
        button:focus-visible, a:focus-visible, input:focus-visible, textarea:focus-visible {
            outline: 3px solid rgba(66, 99, 235, .3);
            outline-offset: 3px;
        }
        button.reject { background: #fff1f3; color: #c53752; box-shadow: none; }
        button.reject:hover { background: #ffe4e9; box-shadow: 0 8px 18px rgba(216, 74, 100, .12); }
        button.secondary { background: #f1f4fb; color: var(--ink); box-shadow: none; }
        button.secondary:hover { background: #e8edfa; box-shadow: 0 8px 18px rgba(32, 49, 91, .08); }
        .app-header {
            position: sticky;
            z-index: 20;
            top: 0;
            border-bottom: 1px solid rgba(226, 231, 242, .85);
            background: rgba(255, 255, 255, .82);
            backdrop-filter: blur(18px);
        }
        .header-inner {
            max-width: 1360px;
            min-height: 72px;
            margin: 0 auto;
            padding: 0 30px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 20px;
        }
        .brand { display: inline-flex; align-items: center; gap: 12px; color: var(--ink); font-size: 15px; font-weight: 800; letter-spacing: -.025em; }
        .brand:hover { color: var(--ink); }
        .brand-mark {
            width: 40px;
            height: 40px;
            display: grid;
            place-items: center;
            border-radius: 14px;
            color: #fff;
            background: linear-gradient(145deg, #6986ff, #3657df);
            box-shadow: 0 8px 17px rgba(66, 99, 235, .25), inset 0 1px rgba(255, 255, 255, .4);
        }
        .brand-mark svg { width: 22px; height: 22px; }
        .header-meta { display: flex; align-items: center; gap: 12px; }
        .portal-label { color: var(--muted); font-size: 12px; font-weight: 700; letter-spacing: .1em; text-transform: uppercase; }
        main { width: min(100% - 60px, 1280px); margin: 0 auto; padding: 38px 0 80px; }
        .notice, .error {
            margin: 0 0 20px;
            padding: 14px 17px;
            border: 1px solid #c4f0e2;
            border-radius: 15px;
            color: #116b56;
            background: #edfbf6;
        }
        .error { border-color: #ffd2da; color: #a52e48; background: #fff2f4; }
        .error ul { margin: 0; padding-left: 20px; }
        h1, h2, h3, p { margin-top: 0; }
        h1 { margin-bottom: 10px; font-size: clamp(30px, 4vw, 43px); line-height: 1.1; letter-spacing: -.05em; }
        h2 { margin: 0; font-size: 19px; line-height: 1.3; letter-spacing: -.025em; }
        h3 { margin-bottom: 7px; font-size: 17px; line-height: 1.35; letter-spacing: -.02em; }
        .muted { color: var(--muted); }
        .auth { width: min(100%, 440px); margin: 8vh auto; }
        .card {
            margin: 14px 0;
            padding: 22px;
            border: 1px solid rgba(226, 231, 242, .95);
            border-radius: 20px;
            background: rgba(255, 255, 255, .92);
            box-shadow: 0 10px 28px rgba(32, 49, 91, .045);
            transform-style: preserve-3d;
            transition: transform .24s ease, box-shadow .24s ease, border-color .24s ease;
            animation: rise-in .48s both;
        }
        .card:nth-of-type(2) { animation-delay: .06s; }
        .grid { display: grid; grid-template-columns: minmax(0, 1.4fr) minmax(280px, .8fr); gap: 22px; align-items: start; }
        .badge {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            padding: 5px 10px;
            border: 1px solid #e1e8ff;
            border-radius: 999px;
            color: #3859d7;
            background: #f0f3ff;
            font-size: 11px;
            font-weight: 800;
            letter-spacing: .035em;
            vertical-align: middle;
        }
        input, textarea {
            width: 100%;
            border: 1px solid #dfe5f0;
            border-radius: 12px;
            padding: 11px 13px;
            color: var(--ink);
            background: #fbfcff;
            transition: border-color .18s ease, box-shadow .18s ease, background .18s ease;
        }
        input:focus, textarea:focus { border-color: #8298ff; background: #fff; box-shadow: 0 0 0 4px rgba(66, 99, 235, .09); outline: 0; }
        textarea { min-height: 96px; resize: vertical; }
        label { display: block; margin: 0 0 7px; color: #495772; font-size: 13px; font-weight: 700; }
        .actions { display: flex; flex-wrap: wrap; gap: 9px; margin-top: 13px; }
        .photos { display: flex; flex-wrap: wrap; gap: 9px; margin-top: 15px; }
        .photos a { overflow: hidden; width: 86px; height: 72px; border: 1px solid var(--line); border-radius: 12px; background: #eef2fb; }
        .photos img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform .35s ease; }
        .photos a:hover img { transform: scale(1.08); }
        .pager { display: flex; justify-content: space-between; gap: 12px; margin: 14px 2px 34px; font-size: 13px; font-weight: 700; }
        .pager a { padding: 7px 10px; border-radius: 9px; }
        .pager a:hover { background: #e9edff; }
        .inline { display: inline; }
        @keyframes rise-in { from { opacity: 0; transform: translateY(12px) scale(.99); } to { opacity: 1; transform: translateY(0) scale(1); } }
        @media (hover: hover) and (prefers-reduced-motion: no-preference) {
            .card:hover { transform: perspective(1100px) translateY(-4px) rotateX(.6deg) rotateY(-.35deg); border-color: #d8e0f6; box-shadow: var(--shadow); }
        }
        @media (max-width: 760px) {
            .header-inner { min-height: 64px; padding: 0 18px; }
            main { width: min(100% - 32px, 600px); padding: 25px 0 56px; }
            .portal-label { display: none; }
            .grid { grid-template-columns: 1fr; gap: 16px; }
            .card { padding: 18px; border-radius: 18px; }
        }
        @media (max-width: 420px) {
            .header-inner { padding: 0 14px; }
            main { width: min(100% - 24px, 600px); }
            .brand { font-size: 14px; }
            .brand-mark { width: 36px; height: 36px; }
            .header-meta button { min-height: 38px; padding: 7px 10px; font-size: 13px; }
        }
        @media (prefers-reduced-motion: reduce) {
            *, *::before, *::after { scroll-behavior: auto !important; animation-duration: .01ms !important; animation-iteration-count: 1 !important; transition-duration: .01ms !important; }
        }
    </style>
</head>
<body>
    <header class="app-header">
        <div class="header-inner">
            <a class="brand" href="{{ route('admin.dashboard') }}">
                <span class="brand-mark" aria-hidden="true">
                    <svg viewBox="0 0 24 24" fill="none"><path d="M4.5 12.5 9.5 17l10-10" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>
                </span>
                <span>NUBB <span class="muted">Lost &amp; Found</span></span>
            </a>
            <div class="header-meta">
                <span class="portal-label">Reviewer portal</span>
                @auth
                    <form class="inline" method="post" action="{{ route('admin.logout') }}">
                        @csrf
                        <button class="secondary" type="submit">Sign out</button>
                    </form>
                @endauth
            </div>
        </div>
    </header>
    <main>
        @if(session('status'))<p class="notice" role="status">{{ session('status') }}</p>@endif
        @if($errors->any())
            <div class="error" role="alert"><ul>@foreach($errors->all() as $error)<li>{{ $error }}</li>@endforeach</ul></div>
        @endif
        @yield('content')
    </main>
</body>
</html>

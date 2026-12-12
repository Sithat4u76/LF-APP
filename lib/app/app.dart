import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/localization.dart';
import '../data/services/campus_api.dart';
import '../data/services/push_notifications.dart';
import '../core/widgets.dart';
import '../features/auth.dart';
import '../features/main_screens.dart';
import '../features/forms.dart';
import '../features/profile.dart';
import 'state.dart';

class App extends StatefulWidget {
  const App({
    super.key,
    required this.prefs,
    this.authOverride,
    this.campusOverride,
  });
  final SharedPreferences prefs;
  final AuthProvider? authOverride;
  final CampusApi? campusOverride;
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthProvider auth =
      widget.authOverride ?? AuthProvider(widget.prefs);
  late final CampusApi api =
      widget.campusOverride ?? CampusApi(() => auth.token);
  late final GoRouter router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (c, s) {
      final p = s.uri.path;
      final public = [
        '/splash',
        '/onboarding',
        '/login',
        '/register',
        '/forgot',
        '/reset',
      ];
      if (!auth.authenticated && !public.contains(p)) {
        return '/login';
      }
      if (auth.authenticated &&
          !auth.verified &&
          p != '/splash' &&
          p != '/verify-email') {
        return '/verify-email';
      }
      if (auth.authenticated && auth.verified && p == '/verify-email') {
        return '/home';
      }
      if (auth.authenticated &&
          ['/login', '/register', '/onboarding'].contains(p)) {
        return '/home';
      }
      return null;
    },
    errorBuilder: (c, s) =>
        Scaffold(body: Center(child: Text(c.t('notFound')))),
    routes: [
      GoRoute(path: '/splash', builder: (c, s) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (c, s) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (c, s) => const AuthScreen()),
      GoRoute(
        path: '/register',
        builder: (c, s) => const AuthScreen(register: true),
      ),
      GoRoute(path: '/forgot', builder: (c, s) => const PasswordScreen()),
      GoRoute(
        path: '/verify-email',
        builder: (c, s) => const VerifyEmailScreen(),
      ),
      GoRoute(
        path: '/reset',
        builder: (c, s) => const PasswordScreen(reset: true),
      ),
      StatefulShellRoute.indexedStack(
        builder: (c, s, shell) => MainShell(shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (c, s) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (c, s) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reports',
                builder: (c, s) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (c, s) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/search', builder: (c, s) => const SearchScreen()),
      GoRoute(path: '/filters', builder: (c, s) => const FilterScreen()),
      GoRoute(
        path: '/item/:id',
        builder: (c, s) => ItemDetailsScreen(s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/report/:type',
        builder: (c, s) => ReportFormScreen(s.pathParameters['type']!),
      ),
      GoRoute(path: '/success', builder: (c, s) => const SuccessScreen()),
      GoRoute(
        path: '/claim/:id',
        builder: (c, s) => ClaimFormScreen(s.pathParameters['id']!),
      ),
      GoRoute(path: '/claims', builder: (c, s) => const ClaimsScreen()),
      GoRoute(
        path: '/claim-details/:id',
        builder: (c, s) => ClaimDetailsScreen(s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/report-details/:id',
        builder: (c, s) => ReportDetailsScreen(s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/notifications',
        builder: (c, s) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (c, s) => const EditProfileScreen(),
      ),
      GoRoute(path: '/language', builder: (c, s) => const LanguageScreen()),
      GoRoute(path: '/help', builder: (c, s) => const InfoScreen('help')),
      GoRoute(path: '/privacy', builder: (c, s) => const InfoScreen('privacy')),
      GoRoute(path: '/about', builder: (c, s) => const InfoScreen('about')),
    ],
  );

  @override
  void initState() {
    super.initState();
    PushNotifications.instance.setNotificationTapHandler(
      () => router.go('/notifications'),
    );
  }

  @override
  Widget build(BuildContext c) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider(
        create: (_) => LocaleProvider(widget.prefs, api: api),
      ),
      Provider.value(value: api),
      ChangeNotifierProvider(create: (_) => ProfileProvider(api)),
      ChangeNotifierProvider(create: (_) => ItemProvider(api)),
      ChangeNotifierProvider(create: (_) => LookupProvider(api)),
      ChangeNotifierProvider(create: (_) => SearchProvider()),
      ChangeNotifierProvider(create: (_) => ReportProvider(api)),
      ChangeNotifierProvider(create: (_) => ClaimProvider(api)),
      ChangeNotifierProvider(create: (_) => NotificationProvider(api)),
      ChangeNotifierProvider(create: (_) => HomeProvider()),
    ],
    child: Consumer<LocaleProvider>(
      builder: (c, l, _) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        locale: l.locale,
        supportedLocales: const [Locale('en'), Locale('km')],
        localizationsDelegates: const [
          AppStrings.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: blue,
            primary: blue,
            surface: const Color(0xfff7f8fc),
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xfff7f8fc),
          fontFamily: 'sans-serif',
          fontFamilyFallback: const ['NotoSansKhmer'],
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xfff7f8fc),
            surfaceTintColor: Colors.transparent,
            centerTitle: false,
            titleTextStyle: TextStyle(
              color: ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: border),
            ),
          ),
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: _SmoothPageTransitions(),
              TargetPlatform.iOS: _SmoothPageTransitions(),
              TargetPlatform.linux: _SmoothPageTransitions(),
              TargetPlatform.macOS: _SmoothPageTransitions(),
              TargetPlatform.windows: _SmoothPageTransitions(),
              TargetPlatform.fuchsia: _SmoothPageTransitions(),
            },
          ),
          navigationBarTheme: NavigationBarThemeData(
            height: 74,
            backgroundColor: Colors.white,
            indicatorColor: blue.withValues(alpha: .1),
            elevation: 8,
            shadowColor: ink.withValues(alpha: .06),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => TextStyle(
                fontSize: 12,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: states.contains(WidgetState.selected) ? blue : muted,
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: blue, width: 1.6),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              minimumSize: const Size(0, 52),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              side: const BorderSide(color: border),
              minimumSize: const Size(0, 52),
            ),
          ),
          snackBarTheme: SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SmoothPageTransitions extends PageTransitionsBuilder {
  const _SmoothPageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(.025, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

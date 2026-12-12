import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/state.dart';
import '../core/localization.dart';
import '../core/widgets.dart';
import '../data/services/auth_api.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashState();
}

class _SplashState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    final profile = context.read<ProfileProvider>();
    Future<void>(() async {
      await auth.restore();
      if (!mounted) {
        return;
      }
      final user = auth.user;
      if (user != null) {
        profile.setEmail((user['email'] ?? '').toString());
        profile.update(
          (user['name'] ?? '').toString(),
          (user['student_id'] ?? '').toString(),
          null,
        );
      }
      context.go(
        auth.authenticated
            ? '/home'
            : auth.onboarded
            ? '/login'
            : '/onboarding',
      );
    });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const AppLogo(size: 80),
          const SizedBox(height: 24),
          Text(
            c.t('app'),
            style: Theme.of(
              c,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(c.t('tagline'), style: const TextStyle(color: muted)),
          const SizedBox(height: 45),
          const CircularProgressIndicator(),
        ],
      ),
    ),
  );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingState();
}

class _OnboardingState extends State<OnboardingScreen> {
  int page = 0;
  final controller = PageController();
  Future<void> done() async {
    await context.read<AuthProvider>().finishOnboarding();
    if (mounted) context.go('/login');
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: done, child: Text(c.t('skip'))),
            ),
            Expanded(
              child: PageView(
                controller: controller,
                onPageChanged: (v) => setState(() => page = v),
                children: List.generate(
                  3,
                  (i) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 210,
                        height: 210,
                        decoration: const BoxDecoration(
                          color: Color(0xffeff6ff),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          [
                            Icons.search_rounded,
                            Icons.inventory_2_outlined,
                            Icons.volunteer_activism_outlined,
                          ][i],
                          size: 100,
                          color: blue,
                        ),
                      ),
                      const SizedBox(height: 48),
                      Text(
                        c.t('onboard${i + 1}'),
                        textAlign: TextAlign.center,
                        style: Theme.of(c).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        c.t('onboard${i + 1}Text'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: muted, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (i) => Container(
                  margin: const EdgeInsets.all(4),
                  width: page == i ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: page == i ? blue : border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: c.t(page == 2 ? 'getStarted' : 'next'),
              onPressed: () => page == 2
                  ? done()
                  : controller.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ),
  );
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.register = false});
  final bool register;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      id = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  bool remember = false,
      terms = false,
      hide = true,
      hideConfirm = true,
      busy = false;
  @override
  void dispose() {
    for (final x in [name, id, email, password, confirm]) {
      x.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final reg = widget.register;
    return Scaffold(
      appBar: reg ? AppBar() : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                const AppLogo(size: 58),
                const SizedBox(height: 26),
                Text(
                  c.t(reg ? 'register' : 'welcome'),
                  style: Theme.of(c).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  c.t('signInSubtitle'),
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 30),
                if (reg) ...[
                  field(c, name, 'name'),
                  const SizedBox(height: 14),
                  field(c, id, 'studentId'),
                  const SizedBox(height: 14),
                ],
                field(c, email, 'email', email: true),
                const SizedBox(height: 14),
                TextFormField(
                  controller: password,
                  obscureText: hide,
                  decoration: InputDecoration(
                    labelText: c.t('password'),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => hide = !hide),
                      icon: Icon(
                        hide
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (v) =>
                      v == null || v.isEmpty || (reg && v.length < 8)
                      ? c.t('passwordShort')
                      : null,
                ),
                if (reg) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: confirm,
                    obscureText: hideConfirm,
                    decoration: InputDecoration(
                      labelText: c.t('confirmPassword'),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => hideConfirm = !hideConfirm),
                        icon: Icon(
                          hideConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (v) =>
                        v != password.text ? c.t('mismatch') : null,
                  ),
                  CheckboxListTile(
                    value: terms,
                    onChanged: (v) => setState(() => terms = v ?? false),
                    title: Text(c.t('terms')),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ] else
                  Row(
                    children: [
                      Checkbox(
                        value: remember,
                        onChanged: (v) => setState(() => remember = v ?? false),
                      ),
                      Expanded(child: Text(c.t('remember'))),
                      TextButton(
                        onPressed: () => c.push('/forgot'),
                        child: Text(c.t('forgot')),
                      ),
                    ],
                  ),
                const SizedBox(height: 18),
                PrimaryButton(
                  label: c.t(reg ? 'register' : 'signIn'),
                  onPressed: busy
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          if (reg && !terms) {
                            ScaffoldMessenger.of(c).showSnackBar(
                              SnackBar(content: Text(c.t('acceptTerms'))),
                            );
                            return;
                          }
                          final auth = c.read<AuthProvider>();
                          final profile = c.read<ProfileProvider>();
                          setState(() => busy = true);
                          try {
                            if (reg) {
                              await auth.register(
                                name.text.trim(),
                                id.text.trim(),
                                email.text.trim(),
                                password.text,
                              );
                            } else {
                              await auth.login(
                                email.text.trim(),
                                password.text,
                                remember,
                              );
                            }
                            final user = auth.user!;
                            profile.setEmail((user['email'] ?? '').toString());
                            profile.update(
                              (user['name'] ?? '').toString(),
                              (user['student_id'] ?? '').toString(),
                              null,
                            );
                            if (c.mounted) c.go('/home');
                          } on ApiFailure catch (e) {
                            if (c.mounted) {
                              final fallback = c.t(
                                e.kind == 'invalid'
                                    ? 'authInvalid'
                                    : e.kind == 'rateLimit'
                                    ? 'authRateLimit'
                                    : 'authNetwork',
                              );
                              ScaffoldMessenger.of(c).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e.kind == 'invalid' && e.message != null
                                        ? e.message!
                                        : fallback,
                                  ),
                                ),
                              );
                            }
                          } catch (_) {
                            if (c.mounted) {
                              ScaffoldMessenger.of(c).showSnackBar(
                                SnackBar(content: Text(c.t('authNetwork'))),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => busy = false);
                          }
                        },
                ),
                const SizedBox(height: 18),
                Center(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(c.t(reg ? 'haveAccount' : 'noAccount')),
                      TextButton(
                        onPressed: () => c.go(reg ? '/login' : '/register'),
                        child: Text(c.t(reg ? 'signIn' : 'register')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  c.t('authLiveNotice'),
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget field(
    BuildContext c,
    TextEditingController ctrl,
    String key, {
    bool email = false,
  }) => TextFormField(
    controller: ctrl,
    keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
    decoration: InputDecoration(labelText: c.t(key)),
    validator: (v) => v == null || v.trim().isEmpty
        ? c.t('required')
        : email && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)
        ? c.t('invalidEmail')
        : null,
  );
}

class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key, this.reset = false});
  final bool reset;
  @override
  State<PasswordScreen> createState() => _PasswordState();
}

class _PasswordState extends State<PasswordScreen> {
  final key = GlobalKey<FormState>();
  final email = TextEditingController();
  bool busy = false, sent = false;
  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: Text(c.t('reset'))),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.t('resetInstructions')),
            const SizedBox(height: 20),
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: c.t('email')),
              validator: (v) =>
                  v == null ||
                      !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)
                  ? c.t('invalidEmail')
                  : null,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: c.t('sendLink'),
              onPressed: busy
                  ? null
                  : () async {
                      if (!key.currentState!.validate()) return;
                      setState(() => busy = true);
                      try {
                        await c.read<AuthProvider>().api.forgot(
                          email.text.trim(),
                        );
                        if (mounted) setState(() => sent = true);
                      } catch (_) {
                        if (c.mounted) {
                          ScaffoldMessenger.of(c).showSnackBar(
                            SnackBar(content: Text(c.t('authNetwork'))),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
            ),
            if (sent) ...[
              const SizedBox(height: 16),
              Text(c.t('resetEmailSent')),
            ],
            const SizedBox(height: 12),
            SecondaryButton(
              label: c.t('backLogin'),
              onPressed: () => c.go('/login'),
            ),
          ],
        ),
      ),
    ),
  );
}

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});
  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailState();
}

class _VerifyEmailState extends State<VerifyEmailScreen> {
  bool busy = false;
  Future<void> run(Future<void> Function() action, String success) async {
    setState(() => busy = true);
    try {
      await action();
      if (mounted && success.isNotEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.t(success))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.t('authNetwork'))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final auth = c.watch<AuthProvider>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 50),
              const AppLogo(size: 60),
              const SizedBox(height: 24),
              Text(
                c.t('verifyTitle'),
                style: Theme.of(c).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(c.t('verifyInstructions')),
              const SizedBox(height: 8),
              Text(
                (auth.user?['email'] ?? '').toString(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (!auth.verificationSent) ...[
                const SizedBox(height: 12),
                Text(
                  c.t('verifySendFailed'),
                  style: const TextStyle(color: Colors.red),
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: c.t('verifiedCheck'),
                onPressed: busy
                    ? null
                    : () => run(() async {
                        await auth.refreshUser();
                        if (!auth.verified && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(context.t('verificationPending')),
                            ),
                          );
                        }
                      }, ''),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                label: c.t('resendVerification'),
                onPressed: busy
                    ? null
                    : () => run(auth.resendVerification, 'verificationSent'),
              ),
              TextButton(
                onPressed: busy ? null : () => run(auth.logout, ''),
                child: Text(c.t('logout')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

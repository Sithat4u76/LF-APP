import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/state.dart';
import '../core/localization.dart';
import '../core/widgets.dart';
import '../data/services/auth_api.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext c) {
    final p = c.watch<ProfileProvider>();
    final menu = <({String key, IconData icon, String route})>[
      (key: 'editProfile', icon: Icons.edit_outlined, route: '/edit-profile'),
      (key: 'reports', icon: Icons.article_outlined, route: '/reports'),
      (key: 'myClaims', icon: Icons.verified_user_outlined, route: '/claims'),
      (key: 'language', icon: Icons.language, route: '/language'),
      (key: 'help', icon: Icons.help_outline, route: '/help'),
      (key: 'privacy', icon: Icons.lock_outline, route: '/privacy'),
      (key: 'about', icon: Icons.info_outline, route: '/about'),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(c.t('profile'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: const Color(0xffeff6ff),
                    backgroundImage: p.photoBytes == null
                        ? null
                        : MemoryImage(p.photoBytes!),
                    child: p.photoBytes == null
                        ? const Icon(Icons.person, color: blue, size: 34)
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        Text(p.studentId, style: const TextStyle(color: muted)),
                        Text(
                          p.email,
                          style: const TextStyle(color: muted),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: menu
                  .map(
                    (m) => ProfileMenuTile(
                      icon: m.icon,
                      title: c.t(m.key),
                      onTap: () => m.route == '/reports'
                          ? c.go(m.route)
                          : c.push(m.route),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 20),
          SecondaryButton(
            label: c.t('logout'),
            onPressed: () async {
              if (await confirmDialog(c, c.t('logoutConfirm')) && c.mounted) {
                try {
                  await c.read<AuthProvider>().logout();
                  if (c.mounted) c.go('/login');
                } on ApiFailure catch (_) {
                  if (c.mounted) {
                    ScaffoldMessenger.of(
                      c,
                    ).showSnackBar(SnackBar(content: Text(c.t('authNetwork'))));
                  }
                }
              }
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfileScreen> {
  final form = GlobalKey<FormState>();
  late TextEditingController name, id;
  bool busy = false;
  String? selectedPhoto;
  Uint8List? preview;
  @override
  void initState() {
    super.initState();
    final p = context.read<ProfileProvider>();
    name = TextEditingController(text: p.name);
    id = TextEditingController(text: p.studentId);
  }

  @override
  void dispose() {
    name.dispose();
    id.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: Text(c.t('editProfile'))),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: InkWell(
              onTap: () async {
                try {
                  final picked = await pickImageWithSource(c);
                  if (picked != null) {
                    final bytes = await picked.readAsBytes();
                    if (mounted) {
                      setState(() {
                        selectedPhoto = picked.path;
                        preview = bytes;
                      });
                    }
                  }
                } catch (_) {
                  if (c.mounted) {
                    ScaffoldMessenger.of(
                      c,
                    ).showSnackBar(SnackBar(content: Text(c.t('imageError'))));
                  }
                }
              },
              child: CircleAvatar(
                radius: 46,
                backgroundColor: const Color(0xffeff6ff),
                backgroundImage:
                    (preview ?? c.watch<ProfileProvider>().photoBytes) == null
                    ? null
                    : MemoryImage(
                        (preview ?? c.watch<ProfileProvider>().photoBytes)!,
                      ),
                child:
                    (preview ?? c.watch<ProfileProvider>().photoBytes) == null
                    ? const Icon(Icons.add_a_photo_outlined, color: blue)
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              c.t('changePhoto'),
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ),
          const SizedBox(height: 28),
          TextFormField(
            controller: name,
            decoration: InputDecoration(labelText: c.t('name')),
            validator: (v) =>
                v == null || v.trim().isEmpty ? c.t('required') : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: id,
            decoration: InputDecoration(labelText: c.t('studentId')),
            validator: (v) =>
                v == null || v.trim().isEmpty ? c.t('required') : null,
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: c.t('save'),
            onPressed: busy
                ? null
                : () async {
                    if (!form.currentState!.validate()) {
                      return;
                    }
                    final profile = c.read<ProfileProvider>();
                    final auth = c.read<AuthProvider>();
                    setState(() => busy = true);
                    try {
                      final trimmedName = name.text.trim();
                      final trimmedId = id.text.trim();
                      await profile.save(trimmedName, trimmedId);
                      auth.updateUserFields({
                        'name': trimmedName,
                        'student_id': trimmedId,
                      });
                      if (selectedPhoto != null) {
                        await profile.uploadPhoto(selectedPhoto!);
                        auth.updateUserFields({'has_photo': true});
                      }
                      if (c.mounted) {
                        ScaffoldMessenger.of(
                          c,
                        ).showSnackBar(SnackBar(content: Text(c.t('saved'))));
                        c.pop();
                      }
                    } on ApiFailure catch (e) {
                      if (c.mounted) {
                        ScaffoldMessenger.of(c).showSnackBar(
                          SnackBar(
                            content: Text(e.message ?? c.t('submitError')),
                          ),
                        );
                      }
                    } catch (_) {
                      if (c.mounted) {
                        ScaffoldMessenger.of(c).showSnackBar(
                          SnackBar(content: Text(c.t('submitError'))),
                        );
                      }
                    } finally {
                      if (mounted) setState(() => busy = false);
                    }
                  },
          ),
        ],
      ),
    ),
  );
}

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});
  @override
  Widget build(BuildContext c) {
    final p = c.watch<LocaleProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(c.t('language'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: ['en', 'km']
            .map(
              (lang) => Card(
                child: ListTile(
                  title: Text(c.t(lang == 'en' ? 'english' : 'khmer')),
                  trailing: p.locale.languageCode == lang
                      ? const Icon(Icons.check_circle, color: blue)
                      : const Icon(Icons.circle_outlined, color: muted),
                  onTap: () => p.setLocale(lang),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class InfoScreen extends StatelessWidget {
  const InfoScreen(this.page, {super.key});
  final String page;
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: Text(c.t(page))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: page == 'about'
          ? [
              const Center(child: AppLogo(size: 72)),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  c.t('app'),
                  style: Theme.of(c).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Center(
                child: Text(
                  c.t('version'),
                  style: const TextStyle(color: muted),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                c.t('university'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(c.t('aboutText')),
              const SizedBox(height: 20),
              Text(c.t('team'), style: const TextStyle(color: muted)),
            ]
          : page == 'privacy'
          ? [Text(c.t('privacyText'), style: const TextStyle(height: 1.6))]
          : [
              Text(
                c.t('faq'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...['howLost', 'howFound', 'howClaim'].map(
                (v) => Card(
                  child: ExpansionTile(
                    title: Text(c.t(v)),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(c.t('${v}Answer')),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                c.t('contact'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                c.t('contactPlaceholder'),
                style: const TextStyle(color: muted),
              ),
            ],
    ),
  );
}

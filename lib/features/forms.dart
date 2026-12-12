import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/state.dart';
import '../core/localization.dart';
import '../core/widgets.dart';
import '../data/models.dart';
import '../data/services/auth_api.dart';

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen(this.type, {super.key});
  final String type;
  @override
  State<ReportFormScreen> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportFormScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(), description = TextEditingController();
  String? category, location;
  DateTime? date;
  List<String> images = [];
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final lost = widget.type == 'lost';
    final lookups = c.watch<LookupProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(c.t(lost ? 'reportLost' : 'reportFound'))),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 20),
            TextFormField(
              controller: name,
              decoration: InputDecoration(labelText: c.t('itemName')),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? c.t('required') : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: InputDecoration(labelText: c.t('category')),
              items: lookups.categories
                  .map((e) => DropdownMenuItem(value: e, child: Text(c.t(e))))
                  .toList(),
              onChanged: (v) => setState(() => category = v),
              validator: (v) => v == null ? c.t('required') : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: location,
              decoration: InputDecoration(labelText: c.t('location')),
              items: lookups.locations
                  .map((e) => DropdownMenuItem(value: e, child: Text(c.t(e))))
                  .toList(),
              onChanged: (v) => setState(() => location = v),
              validator: (v) => v == null ? c.t('required') : null,
            ),
            const SizedBox(height: 16),
            FormField<DateTime>(
              validator: (_) => date == null ? c.t('required') : null,
              builder: (state) => InputDecorator(
                decoration: InputDecoration(
                  labelText: c.t(lost ? 'dateLost' : 'dateFound'),
                  errorText: state.errorText,
                ),
                child: InkWell(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: c,
                      initialDate: date ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (d != null) {
                      setState(() {
                        date = d;
                        state.didChange(d);
                      });
                    }
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          date == null ? c.t('pickDate') : dateText(date!),
                        ),
                      ),
                      const Icon(Icons.calendar_today_outlined, color: muted),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: description,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: c.t('description'),
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? c.t('required') : null,
            ),
            const SizedBox(height: 20),
            ImagePickerWidget(
              images: images,
              onChanged: (v) => setState(() => images = v),
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: c.t('submitReport'),
              onPressed: busy
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      setState(() => busy = true);
                      final item = CampusItem(
                        id: '',
                        name: name.text.trim(),
                        category: category!,
                        location: location!,
                        date: date!,
                        description: description.text.trim(),
                        type: widget.type,
                        images: List.of(images),
                      );
                      try {
                        await c.read<ReportProvider>().submit(item);
                        if (c.mounted) c.go('/success');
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
}

class SuccessScreen extends StatelessWidget {
  const SuccessScreen({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: const BoxDecoration(
                color: Color(0xffdcfce7),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 64,
                color: Color(0xff16a34a),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              c.t('submitted'),
              style: Theme.of(
                c,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              c.t('submittedText'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, height: 1.5),
            ),
            const SizedBox(height: 18),
            StatusBadge('pendingReview'),
            const SizedBox(height: 40),
            PrimaryButton(
              label: c.t('viewReports'),
              onPressed: () => c.go('/reports'),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: c.t('backHome'),
              onPressed: () => c.go('/home'),
            ),
          ],
        ),
      ),
    ),
  );
}

class ClaimFormScreen extends StatefulWidget {
  const ClaimFormScreen(this.id, {super.key});
  final String id;
  @override
  State<ClaimFormScreen> createState() => _ClaimFormState();
}

class _ClaimFormState extends State<ClaimFormScreen> {
  final form = GlobalKey<FormState>();
  final ownership = TextEditingController(), extra = TextEditingController();
  List<String> images = [];
  bool busy = false;
  @override
  void dispose() {
    ownership.dispose();
    extra.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final item = c.read<ItemProvider>().byId(widget.id);
    if (item == null || item.type != 'found' || item.status != 'available') {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyStateWidget(c.t('notFound')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(c.t('claimRequest'))),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ItemListCard(item),
            const SizedBox(height: 20),
            TextFormField(
              controller: ownership,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: c.t('ownership'),
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? c.t('required') : null,
            ),
            const SizedBox(height: 16),
            Text(
              c.t('evidence'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ImagePickerWidget(
              images: images,
              onChanged: (v) => setState(() => images = v),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: extra,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: c.t('additional'),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xffeff6ff),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_outline, color: blue, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      c.t('privacyNotice'),
                      style: const TextStyle(color: muted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: c.t('submitClaim'),
              onPressed: busy
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      setState(() => busy = true);
                      try {
                        await c.read<ClaimProvider>().submit(
                          item,
                          ownership.text.trim(),
                          extra.text.trim(),
                          images,
                        );
                        if (c.mounted) {
                          ScaffoldMessenger.of(c).showSnackBar(
                            SnackBar(content: Text(c.t('claimSubmitted'))),
                          );
                          c.pushReplacement('/claims');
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
            const SizedBox(height: 10),
            SecondaryButton(label: c.t('cancel'), onPressed: () => c.pop()),
          ],
        ),
      ),
    );
  }
}

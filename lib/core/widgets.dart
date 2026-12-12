import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../data/services/campus_api.dart';
import '../data/models.dart';
import 'localization.dart';

const blue = Color(0xff315cff),
    ink = Color(0xff0f172a),
    muted = Color(0xff667085),
    border = Color(0xffe7ebf3);

class AnimatedEntrance extends StatelessWidget {
  const AnimatedEntrance({super.key, required this.child, this.delay = 0});
  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
      duration: reduceMotion
          ? Duration.zero
          : Duration(milliseconds: 420 + delay),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: Transform.scale(scale: .985 + (.015 * value), child: child),
        ),
      ),
    );
  }
}

class MotionSurface extends StatefulWidget {
  const MotionSurface({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
  });
  final Widget child;
  final VoidCallback onTap;
  final BorderRadius borderRadius;

  @override
  State<MotionSurface> createState() => _MotionSurfaceState();
}

class _MotionSurfaceState extends State<MotionSurface> {
  bool pressed = false;

  void setPressed(bool value) {
    if (pressed != value && mounted) setState(() => pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => setPressed(true),
      onPointerUp: (_) => setPressed(false),
      onPointerCancel: (_) => setPressed(false),
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 170),
        curve: Curves.easeOutCubic,
        transformAlignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .001)
          ..rotateX(pressed && !reduceMotion ? .012 : 0)
          ..rotateY(pressed && !reduceMotion ? -.012 : 0),
        child: AnimatedScale(
          scale: pressed && !reduceMotion ? .985 : 1,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 170),
          curve: Curves.easeOutCubic,
          child: Material(
            color: Colors.transparent,
            borderRadius: widget.borderRadius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: widget.borderRadius,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

int itemGridColumns(double width) => width >= 1100
    ? 4
    : width >= 760
    ? 3
    : 2;

String dateText(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
IconData categoryIcon(String c) => switch (c) {
  'electronics' => Icons.headphones_rounded,
  'documents' => Icons.badge_outlined,
  'bags' => Icons.backpack_outlined,
  'accessories' => Icons.watch_outlined,
  'keys' => Icons.key_rounded,
  'books' => Icons.menu_book_rounded,
  _ => Icons.inventory_2_outlined,
};

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 48});
  final double size;
  @override
  Widget build(BuildContext c) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xff315cff), Color(0xff7190ff)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(size * .27),
      boxShadow: [
        BoxShadow(
          color: blue.withValues(alpha: .2),
          blurRadius: size * .24,
          offset: Offset(0, size * .1),
        ),
      ],
    ),
    child: Icon(Icons.search_rounded, color: Colors.white, size: size * .7),
  );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext c) => SizedBox(
    width: double.infinity,
    height: 54,
    child: FilledButton(onPressed: onPressed, child: Text(label)),
  );
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext c) => SizedBox(
    width: double.infinity,
    height: 54,
    child: OutlinedButton(onPressed: onPressed, child: Text(label)),
  );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext c) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: Theme.of(
            c,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
    ],
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext c) {
    final isGood = [
      'found',
      'approved',
      'available',
      'returned',
    ].contains(status);
    final color = isGood
        ? const Color(0xff16a34a)
        : ['lost', 'rejected', 'closed'].contains(status)
        ? const Color(0xffdc2626)
        : const Color(0xffb87908);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        c.t(status),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

class RemoteItemImage extends StatefulWidget {
  const RemoteItemImage({
    super.key,
    required this.path,
    required this.fallback,
  });
  final String path;
  final Widget fallback;
  @override
  State<RemoteItemImage> createState() => _RemoteItemImageState();
}

class _RemoteItemImageState extends State<RemoteItemImage> {
  late Future<List<int>> bytes;
  @override
  void initState() {
    super.initState();
    bytes = context.read<CampusApi>().image(widget.path);
  }

  @override
  void didUpdateWidget(covariant RemoteItemImage old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) {
      bytes = context.read<CampusApi>().image(widget.path);
    }
  }

  @override
  Widget build(BuildContext c) => FutureBuilder<List<int>>(
    future: bytes,
    builder: (c, s) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: s.hasData
          ? Image.memory(
              Uint8List.fromList(s.data!),
              key: ValueKey(widget.path),
              fit: BoxFit.cover,
            )
          : SizedBox.expand(
              key: ValueKey('loading-${widget.path}'),
              child: widget.fallback,
            ),
    ),
  );
}

class LocalImagePreview extends StatelessWidget {
  const LocalImagePreview(this.path, {super.key});
  final String path;
  @override
  Widget build(BuildContext c) => FutureBuilder<Uint8List>(
    future: XFile(path).readAsBytes(),
    builder: (c, s) => s.hasData
        ? Image.memory(s.data!, width: 76, height: 76, fit: BoxFit.cover)
        : const SizedBox(
            width: 76,
            height: 76,
            child: Icon(Icons.image_outlined),
          ),
  );
}

class ItemPicture extends StatelessWidget {
  const ItemPicture(this.item, {super.key, this.height = 135});
  final CampusItem item;
  final double height;
  @override
  Widget build(BuildContext c) => Container(
    height: height,
    width: double.infinity,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xffedf2ff), Color(0xfff5f7ff)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(14),
    ),
    clipBehavior: Clip.antiAlias,
    child: item.images.isNotEmpty
        ? RemoteItemImage(
            path: item.images.first,
            fallback: Icon(
              categoryIcon(item.category),
              size: height * .42,
              color: blue.withValues(alpha: .6),
            ),
          )
        : Icon(
            categoryIcon(item.category),
            size: height * .42,
            color: blue.withValues(alpha: .6),
          ),
  );
}

class ItemGridCard extends StatelessWidget {
  const ItemGridCard(this.item, {super.key});
  final CampusItem item;
  @override
  Widget build(BuildContext c) => MotionSurface(
    borderRadius: BorderRadius.circular(18),
    onTap: () => c.push('/item/${item.id}'),
    child: Ink(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: ink.withValues(alpha: .035),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Hero(
                    tag: 'item-image-${item.id}',
                    child: ItemPicture(item, height: 130),
                  ),
                ),
                Positioned(top: 8, left: 8, child: StatusBadge(item.type)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            c.t(item.name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: muted),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  c.t(item.location),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            dateText(item.date),
            style: const TextStyle(fontSize: 12, color: muted),
          ),
        ],
      ),
    ),
  );
}

class ItemListCard extends StatelessWidget {
  const ItemListCard(
    this.item, {
    super.key,
    this.onTap,
    this.status,
    this.displayDate,
  });
  final CampusItem item;
  final VoidCallback? onTap;
  final String? status;
  final DateTime? displayDate;
  @override
  Widget build(BuildContext c) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.all(12),
      onTap: onTap ?? () => c.push('/item/${item.id}'),
      leading: SizedBox(width: 62, child: ItemPicture(item, height: 62)),
      title: Text(
        c.t(item.name),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${c.t(item.location)} · ${dateText(displayDate ?? item.date)}',
        maxLines: 2,
      ),
      trailing: StatusBadge(status ?? item.type),
    ),
  );
}

class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext c) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off_rounded, size: 60, color: muted),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(
              c,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted),
            ),
          ],
        ],
      ),
    ),
  );
}

class ImagePickerWidget extends StatelessWidget {
  const ImagePickerWidget({
    super.key,
    required this.images,
    required this.onChanged,
  });
  final List<String> images;
  final ValueChanged<List<String>> onChanged;
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(c.t('photos'), style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ...images.map(
            (p) => Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LocalImagePreview(p),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: InkWell(
                    onTap: () => onChanged(List.of(images)..remove(p)),
                    child: const CircleAvatar(
                      radius: 12,
                      backgroundColor: ink,
                      child: Icon(Icons.close, size: 15, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (images.length < 4)
            InkWell(
              onTap: () async {
                try {
                  final picked = await pickImageWithSource(c);
                  if (picked != null) {
                    onChanged([...images, picked.path]);
                  }
                } catch (_) {
                  if (c.mounted) {
                    ScaffoldMessenger.of(
                      c,
                    ).showSnackBar(SnackBar(content: Text(c.t('imageError'))));
                  }
                }
              },
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: const Color(0xffeff6ff),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.add_photo_alternate_outlined,
                  color: blue,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        c.t('photoHint'),
        style: const TextStyle(color: muted, fontSize: 12),
      ),
    ],
  );
}

class ProfileMenuTile extends StatelessWidget {
  const ProfileMenuTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext c) => ListTile(
    onTap: onTap,
    leading: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: const Color(0xffeff6ff),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: blue, size: 20),
    ),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    trailing: const Icon(Icons.chevron_right, color: muted),
  );
}

Future<XFile?> pickImageWithSource(BuildContext c) async {
  ImageSource? source = ImageSource.gallery;
  if (!kIsWeb) {
    source = await showModalBottomSheet<ImageSource>(
      context: c,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: blue),
              title: Text(c.t('takePhoto')),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: blue),
              title: Text(c.t('chooseGallery')),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
  if (source == null) {
    return null;
  }
  return ImagePicker().pickImage(source: source, imageQuality: 80);
}

Future<void> showPhotoViewer(
  BuildContext c,
  List<String> paths, {
  int initialIndex = 0,
}) async {
  if (paths.isEmpty) {
    return;
  }
  await showDialog<void>(
    context: c,
    barrierColor: Colors.black87,
    builder: (dialogContext) =>
        _PhotoViewerDialog(paths: paths, initialIndex: initialIndex),
  );
}

class _PhotoViewerDialog extends StatefulWidget {
  const _PhotoViewerDialog({required this.paths, required this.initialIndex});
  final List<String> paths;
  final int initialIndex;
  @override
  State<_PhotoViewerDialog> createState() => _PhotoViewerDialogState();
}

class _PhotoViewerDialogState extends State<_PhotoViewerDialog> {
  late final PageController controller;
  late int index;
  @override
  void initState() {
    super.initState();
    index = widget.initialIndex.clamp(0, widget.paths.length - 1);
    controller = PageController(initialPage: index);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Dialog.fullscreen(
    backgroundColor: Colors.black,
    child: SafeArea(
      child: Stack(
        children: [
          PageView.builder(
            controller: controller,
            itemCount: widget.paths.length,
            onPageChanged: (v) => setState(() => index = v),
            itemBuilder: (context, i) => InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: RemoteItemImage(
                  path: widget.paths[i],
                  fallback: const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (widget.paths.length > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${index + 1} / ${widget.paths.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                IconButton.filled(
                  tooltip: c.t('close'),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(c),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Future<bool> confirmDialog(BuildContext c, String text) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text(c.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(c.t('confirm')),
          ),
        ],
      ),
    ) ??
    false;

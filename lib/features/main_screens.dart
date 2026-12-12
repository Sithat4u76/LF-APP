import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/state.dart';
import '../core/localization.dart';
import '../core/widgets.dart';
import '../data/services/auth_api.dart';
import '../data/services/campus_api.dart';

Future<void> _refreshAll(BuildContext c) async {
  try {
    await Future.wait([
      c.read<ItemProvider>().load(),
      c.read<ReportProvider>().load(),
      c.read<ClaimProvider>().load(),
      c.read<NotificationProvider>().load(),
    ]);
  } catch (_) {
    if (c.mounted) {
      ScaffoldMessenger.of(
        c,
      ).showSnackBar(SnackBar(content: Text(c.t('authNetwork'))));
    }
  }
}

class MainShell extends StatefulWidget {
  const MainShell(this.shell, {super.key});
  final StatefulNavigationShell shell;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late Future<void> loading;
  @override
  void initState() {
    super.initState();
    loading = Future.microtask(load);
  }

  Future<void> load() async {
    await Future.wait([
      context.read<ItemProvider>().load(),
      context.read<LookupProvider>().load(),
      context.read<ReportProvider>().load(),
      context.read<ClaimProvider>().load(),
      context.read<NotificationProvider>().load(),
      context.read<ProfileProvider>().loadPhoto(
        context.read<AuthProvider>().user?['has_photo'] == true,
      ),
    ]);
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    body: FutureBuilder<void>(
      future: loading,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(c.t('authNetwork'), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: c.t('retry'),
                    onPressed: () => setState(() => loading = load()),
                  ),
                  TextButton(
                    onPressed: () async {
                      try {
                        await c.read<AuthProvider>().logout();
                      } catch (_) {
                        if (c.mounted) {
                          ScaffoldMessenger.of(c).showSnackBar(
                            SnackBar(content: Text(c.t('authNetwork'))),
                          );
                        }
                      }
                    },
                    child: Text(c.t('logout')),
                  ),
                ],
              ),
            ),
          );
        }
        return widget.shell;
      },
    ),
    bottomNavigationBar: NavigationBar(
      animationDuration: const Duration(milliseconds: 320),
      selectedIndex: widget.shell.currentIndex,
      onDestinationSelected: (i) => widget.shell.goBranch(
        i,
        initialLocation: i == widget.shell.currentIndex,
      ),
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home_rounded),
          label: c.t('home'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.travel_explore_outlined),
          selectedIcon: const Icon(Icons.travel_explore_rounded),
          label: c.t('explore'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.article_outlined),
          selectedIcon: const Icon(Icons.article_rounded),
          label: c.t('reports'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.person_outline),
          selectedIcon: const Icon(Icons.person_rounded),
          label: c.t('profile'),
        ),
      ],
    ),
  );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext c) {
    final categoryOptions = c.watch<LookupProvider>().categories;
    final items = c
        .watch<ItemProvider>()
        .items
        .where((i) => i.type == 'found')
        .take(4)
        .toList();
    final profile = c.watch<ProfileProvider>();
    final unread = c
        .watch<NotificationProvider>()
        .notices
        .where((n) => !n.read)
        .length;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => _refreshAll(c),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
          Row(
            children: [
              const AppLogo(size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.t('app'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      c.t('home'),
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: c.t('refresh'),
                onPressed: () => _refreshAll(c),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: muted,
                  side: const BorderSide(color: border),
                ),
                icon: const Icon(Icons.refresh_rounded),
              ),
              Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: IconButton.filledTonal(
                  onPressed: () => c.push('/notifications'),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: muted,
                    side: const BorderSide(color: border),
                  ),
                  icon: const Icon(Icons.notifications_none_rounded),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: InkWell(
                  onTap: () => c.go('/profile'),
                  customBorder: const CircleBorder(),
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xffeff2ff),
                    backgroundImage: profile.photoBytes == null
                        ? null
                        : MemoryImage(profile.photoBytes!),
                    child: profile.photoBytes == null
                        ? const Icon(Icons.person_rounded, color: blue)
                        : null,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AnimatedEntrance(
            child: Container(
              constraints: const BoxConstraints(minHeight: 174),
              padding: const EdgeInsets.all(21),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xff2443a8),
                    Color(0xff4263eb),
                    Color(0xff7289ff),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: blue.withValues(alpha: .19),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -38,
                    top: -62,
                    child: Container(
                      width: 174,
                      height: 174,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .13),
                          width: 22,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              c.t('hello'),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .82),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              profile.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 25,
                                letterSpacing: -.5,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              c.t('homeSubtitle'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .88),
                                height: 1.35,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: () => c.push('/report/lost'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 0,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(
                                Icons.add_circle_outline,
                                size: 18,
                              ),
                              label: Text(c.t('reportLost')),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.travel_explore_rounded,
                        size: 76,
                        color: Colors.white.withValues(alpha: .2),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          InkWell(
            onTap: () => c.push('/search'),
            child: IgnorePointer(
              child: TextField(
                decoration: InputDecoration(
                  hintText: c.t('searchHint'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: const Icon(Icons.tune_rounded),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 17),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(17),
                    borderSide: const BorderSide(color: border),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          SectionHeader(c.t('quickActions')),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Action(
                  icon: Icons.search_off_rounded,
                  title: c.t('reportLost'),
                  onTap: () => c.push('/report/lost'),
                  solid: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Action(
                  icon: Icons.inventory_2_outlined,
                  title: c.t('reportFound'),
                  onTap: () => c.push('/report/found'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          SectionHeader(c.t('categories')),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categoryOptions.length,
              separatorBuilder: (context, index) => const SizedBox(width: 16),
              itemBuilder: (c, i) {
                final cat = categoryOptions[i];
                return MotionSurface(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    final s = c.read<SearchProvider>();
                    s.reset();
                    s.setCategory(cat);
                    c.go('/explore');
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xfff0f3ff), Colors.white],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(color: border),
                          borderRadius: BorderRadius.circular(19),
                        ),
                        child: Icon(categoryIcon(cat), color: blue),
                      ),
                      const SizedBox(height: 7),
                      Text(c.t(cat), style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          SectionHeader(
            c.t('recentFound'),
            action: c.t('viewAll'),
            onTap: () {
              c.read<SearchProvider>().reset();
              c.read<SearchProvider>().setType('found');
              c.go('/explore');
            },
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = itemGridColumns(constraints.maxWidth);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: columns >= 4
                      ? 1
                      : columns == 3
                      ? .85
                      : .75,
                ),
                itemCount: items.length,
                itemBuilder: (c, i) => AnimatedEntrance(
                  key: ValueKey(items[i].id),
                  delay: i * 55,
                  child: ItemGridCard(items[i]),
                ),
              );
            },
          ),
        ],
      ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.title,
    required this.onTap,
    this.solid = false,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool solid;
  @override
  Widget build(BuildContext c) => MotionSurface(
    onTap: onTap,
    child: Ink(
      height: 112,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: solid
            ? const LinearGradient(
                colors: [Color(0xff315cff), Color(0xff6680ff)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: solid ? null : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: solid ? null : Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: ink.withValues(alpha: solid ? .1 : .035),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: solid ? Colors.white : blue),
          Text(
            title,
            style: TextStyle(
              color: solid ? Colors.white : blue,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final TextEditingController queryCtrl;
  @override
  void initState() {
    super.initState();
    queryCtrl = TextEditingController(
      text: context.read<SearchProvider>().query,
    );
  }

  @override
  void dispose() {
    queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final categoryOptions = c.watch<LookupProvider>().categories;
    final search = c.watch<SearchProvider>();
    if (queryCtrl.text != search.query) {
      queryCtrl.value = TextEditingValue(
        text: search.query,
        selection: TextSelection.collapsed(offset: search.query.length),
      );
    }
    final items = search.filter(c.watch<ItemProvider>().items);
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.t('explore'),
                  style: Theme.of(c).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: queryCtrl,
                        onChanged: search.setQuery,
                        decoration: InputDecoration(
                          hintText: c.t('searchHint'),
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: IconButton(
                            onPressed: () => c.push('/search'),
                            icon: const Icon(Icons.arrow_forward),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      onPressed: () => c.push('/filters'),
                      icon: const Icon(Icons.tune),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['all', 'lost', 'found']
                        .map(
                          (v) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(c.t(v)),
                              selected: search.type == v,
                              onSelected: (_) => search.setType(v),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['all', ...categoryOptions]
                        .map(
                          (v) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(c.t(v)),
                              selected: search.category == v,
                              onSelected: (_) => search.setCategory(v),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => c.read<ItemProvider>().load(),
              child: items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 320,
                          child: EmptyStateWidget(
                            c.t('noResults'),
                            subtitle: c.t('trySearch'),
                          ),
                        ),
                      ],
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = itemGridColumns(constraints.maxWidth);
                        return GridView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: columns >= 4
                                    ? 1
                                    : columns == 3
                                    ? .85
                                    : .75,
                              ),
                          itemCount: items.length,
                          itemBuilder: (c, i) => AnimatedEntrance(
                            key: ValueKey(items[i].id),
                            delay: i * 45,
                            child: ItemGridCard(items[i]),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late TextEditingController ctrl;
  @override
  void initState() {
    super.initState();
    ctrl = TextEditingController(text: context.read<SearchProvider>().query);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final s = c.watch<SearchProvider>();
    final items = s.filter(c.watch<ItemProvider>().items);
    return Scaffold(
      appBar: AppBar(
        title: Text(c.t('results')),
        actions: [
          IconButton(
            onPressed: () => c.push('/filters'),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: TextField(
              controller: ctrl,
              onChanged: s.setQuery,
              decoration: InputDecoration(
                hintText: c.t('searchHint'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: c.t('clear'),
                  onPressed: () {
                    ctrl.clear();
                    s.setQuery('');
                  },
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${c.t('results')} · ${items.length}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyStateWidget(c.t('noResults'), subtitle: c.t('trySearch'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (c, i) => ItemListCard(items[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class FilterScreen extends StatefulWidget {
  const FilterScreen({super.key});
  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  late String type, category, location, sort;
  DateTime? from, to;
  @override
  void initState() {
    super.initState();
    final s = context.read<SearchProvider>();
    type = s.type;
    category = s.category;
    location = s.location;
    sort = s.sort;
    from = s.start;
    to = s.end;
  }

  Widget dropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> change,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: context.t(label)),
      items: options
          .map((e) => DropdownMenuItem(value: e, child: Text(context.t(e))))
          .toList(),
      onChanged: (v) {
        if (v != null) setState(() => change(v));
      },
    ),
  );
  Future<void> pick(bool start) async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) {
      setState(() {
        if (start) {
          from = d;
        } else {
          to = d;
        }
      });
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: Text(c.t('filter'))),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          dropdown('itemType', type, ['all', 'lost', 'found'], (v) => type = v),
          dropdown('category', category, [
            'all',
            ...c.watch<LookupProvider>().categories,
          ], (v) => category = v),
          dropdown('location', location, [
            'all',
            ...c.watch<LookupProvider>().locations,
          ], (v) => location = v),
          dropdown('sort', sort, ['newest', 'oldest', 'az'], (v) => sort = v),
          Text(
            c.t('dateRange'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () => pick(true),
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    from == null ? c.t('startDate') : dateText(from!),
                  ),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: () => pick(false),
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(to == null ? c.t('endDate') : dateText(to!)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: c.t('apply'),
            onPressed: () {
              if (from != null && to != null && from!.isAfter(to!)) {
                ScaffoldMessenger.of(
                  c,
                ).showSnackBar(SnackBar(content: Text(c.t('dateRange'))));
                return;
              }
              c.read<SearchProvider>().apply(
                newType: type,
                newCategory: category,
                newLocation: location,
                newSort: sort,
                from: from,
                to: to,
              );
              c.pop();
            },
          ),
          const SizedBox(height: 12),
          SecondaryButton(
            label: c.t('resetFilters'),
            onPressed: () {
              c.read<SearchProvider>().reset();
              setState(() {
                type = category = location = 'all';
                sort = 'newest';
                from = to = null;
              });
            },
          ),
        ],
      ),
    ),
  );
}

class ItemDetailsScreen extends StatelessWidget {
  const ItemDetailsScreen(this.id, {super.key});
  final String id;

  Future<String?> _askFlagReason(BuildContext c) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(c.t('reportPost')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.t('reportPostConfirm')),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: c.t('flagReasonLabel'),
                hintText: c.t('flagReasonHint'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: Text(c.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              Navigator.pop(d, text.isEmpty ? 'Reported by user' : text);
            },
            child: Text(c.t('confirm')),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  @override
  Widget build(BuildContext c) {
    final item = c.watch<ItemProvider>().byId(id);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyStateWidget(c.t('notFound')),
      );
    }
    final isOwner =
        item.userId != null &&
        item.userId == c.watch<AuthProvider>().currentUserId;
    return Scaffold(
      appBar: AppBar(title: Text(c.t('details'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GestureDetector(
            onTap: item.images.isEmpty
                ? null
                : () => showPhotoViewer(c, item.images),
            child: Hero(
              tag: 'item-image-${item.id}',
              child: ItemPicture(item, height: 250),
            ),
          ),
          if (item.images.length > 1) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 70,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: item.images.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => showPhotoViewer(c, item.images, initialIndex: i),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 70,
                      child: RemoteItemImage(
                        path: item.images[i],
                        fallback: const Icon(Icons.image),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  c.t(item.name),
                  style: Theme.of(c).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              StatusBadge(item.type),
            ],
          ),
          const SizedBox(height: 18),
          _Info(Icons.category_outlined, c.t('category'), c.t(item.category)),
          _Info(
            Icons.location_on_outlined,
            c.t('location'),
            c.t(item.location),
          ),
          _Info(
            Icons.calendar_today_outlined,
            c.t('date'),
            dateText(item.date),
          ),
          const Divider(height: 36),
          Text(
            c.t('description'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            c.t(item.description),
            style: const TextStyle(color: muted, height: 1.5),
          ),
          const SizedBox(height: 20),
          _Info(Icons.person_outline, c.t('reportedBy'), item.reporter),
          _Info(
            Icons.schedule,
            c.t('reportedOn'),
            dateText(item.createdAt ?? item.date),
          ),
          const SizedBox(height: 24),
          if (item.type == 'found' && item.status == 'available' && !isOwner)
            PrimaryButton(
              label: c.t('claimItem'),
              onPressed: () => c.push('/claim/${item.id}'),
            ),
          if (isOwner)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xffeff6ff),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: blue, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      c.t('ownItemNotice'),
                      style: const TextStyle(color: muted),
                    ),
                  ),
                ],
              ),
            ),
          TextButton(
            onPressed: () async {
              final reason = await _askFlagReason(c);
              if (reason != null && c.mounted) {
                try {
                  await c.read<CampusApi>().post('/items/${item.id}/flags', {
                    'reason': reason,
                  });
                  if (c.mounted) {
                    ScaffoldMessenger.of(
                      c,
                    ).showSnackBar(SnackBar(content: Text(c.t('flagged'))));
                  }
                } on ApiFailure catch (e) {
                  if (c.mounted) {
                    ScaffoldMessenger.of(c).showSnackBar(
                      SnackBar(content: Text(e.message ?? c.t('authNetwork'))),
                    );
                  }
                } catch (_) {
                  if (c.mounted) {
                    ScaffoldMessenger.of(c).showSnackBar(
                      SnackBar(content: Text(c.t('authNetwork'))),
                    );
                  }
                }
              }
            },
            child: Text(c.t('reportPost')),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(icon, color: blue, size: 21),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: muted, fontSize: 12)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    ),
  );
}

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext c) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: Text(c.t('reports')),
        bottom: TabBar(
          tabs: ['all', 'lost', 'found'].map((x) => Tab(text: c.t(x))).toList(),
        ),
      ),
      body: TabBarView(
        children: ['all', 'lost', 'found'].map((type) {
          final reports = c
              .watch<ReportProvider>()
              .reports
              .where((r) => type == 'all' || r.type == type)
              .toList();
          return RefreshIndicator(
            onRefresh: () => c.read<ReportProvider>().load(),
            child: reports.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: 360,
                        child: EmptyStateWidget(
                          c.t('emptyReports'),
                          subtitle: c.t('emptyHint'),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: reports.length,
                    itemBuilder: (c, i) => ItemListCard(
                      reports[i],
                      status: reports[i].review,
                      displayDate: reports[i].createdAt,
                      onTap: () => c.push('/report-details/${reports[i].id}'),
                    ),
                  ),
          );
        }).toList(),
      ),
    ),
  );
}

class ClaimsScreen extends StatelessWidget {
  const ClaimsScreen({super.key});
  @override
  Widget build(BuildContext c) => DefaultTabController(
    length: 4,
    child: Scaffold(
      appBar: AppBar(
        title: Text(c.t('myClaims')),
        bottom: TabBar(
          isScrollable: true,
          tabs: [
            'all',
            'pending',
            'approved',
            'rejected',
          ].map((v) => Tab(text: c.t(v))).toList(),
        ),
      ),
      body: TabBarView(
        children: ['all', 'pending', 'approved', 'rejected'].map((v) {
          final claims = c
              .watch<ClaimProvider>()
              .claims
              .where((x) => v == 'all' || x.status == v)
              .toList();
          return RefreshIndicator(
            onRefresh: () => c.read<ClaimProvider>().load(),
            child: claims.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: 360,
                        child: EmptyStateWidget(
                          c.t('emptyClaims'),
                          subtitle: c.t('emptyHint'),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: claims.length,
                    itemBuilder: (c, i) => ItemListCard(
                      claims[i].item,
                      status: claims[i].status,
                      displayDate: claims[i].date,
                      onTap: () => c.push('/claim-details/${claims[i].id}'),
                    ),
                  ),
          );
        }).toList(),
      ),
    ),
  );
}

class ClaimDetailsScreen extends StatelessWidget {
  const ClaimDetailsScreen(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext c) {
    final claim = c.watch<ClaimProvider>().byId(id);
    if (claim == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyStateWidget(c.t('notFound')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(c.t('claimDetails'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ItemListCard(claim.item),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusBadge(claim.status),
          ),
          _Info(Icons.calendar_today, c.t('submittedOn'), dateText(claim.date)),
          const SizedBox(height: 20),
          Text(
            c.t('ownership'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(c.t(claim.explanation)),
          if (claim.extra.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              c.t('additional'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(claim.extra),
          ],
          if (claim.evidence.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              c.t('submittedEvidence'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 84,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: claim.evidence.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () =>
                      showPhotoViewer(c, claim.evidence, initialIndex: i),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 84,
                      child: RemoteItemImage(
                        path: claim.evidence[i],
                        fallback: Container(
                          color: const Color(0xffeff6ff),
                          child: const Icon(Icons.image_outlined, color: blue),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (claim.status == 'rejected') ...[
            const SizedBox(height: 20),
            Text(
              c.t('reviewMessage'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              claim.reviewMessage.isEmpty
                  ? c.t('reviewRejected')
                  : claim.reviewMessage,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: c.t('claimItem'),
              onPressed: () => c.push('/claim/${claim.item.id}'),
            ),
          ],
          const SizedBox(height: 24),
          Text(c.t('privacyNotice'), style: const TextStyle(color: muted)),
        ],
      ),
    );
  }
}

class ReportDetailsScreen extends StatelessWidget {
  const ReportDetailsScreen(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext c) {
    final item = c.watch<ReportProvider>().byId(id);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyStateWidget(c.t('notFound')),
      );
    }
    final canDelete =
        item.review == 'pendingReview' || item.review == 'rejected';
    return Scaffold(
      appBar: AppBar(title: Text(c.t('reportDetails'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GestureDetector(
            onTap: item.images.isEmpty
                ? null
                : () => showPhotoViewer(c, item.images),
            child: ItemPicture(item, height: 220),
          ),
          if (item.images.length > 1) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 70,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: item.images.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => showPhotoViewer(c, item.images, initialIndex: i),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 70,
                      child: RemoteItemImage(
                        path: item.images[i],
                        fallback: const Icon(Icons.image),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            c.t(item.name),
            style: Theme.of(
              c,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              StatusBadge(item.type),
              StatusBadge(item.review),
              StatusBadge(item.status),
            ],
          ),
          const SizedBox(height: 20),
          _Info(
            Icons.location_on_outlined,
            c.t('location'),
            c.t(item.location),
          ),
          _Info(
            Icons.calendar_today_outlined,
            c.t('date'),
            dateText(item.date),
          ),
          const SizedBox(height: 16),
          Text(
            c.t('description'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(c.t(item.description)),
          if (item.reviewMessage.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xffeff6ff),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.t('reviewMessage'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(item.reviewMessage),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            c.t('timeline'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          _Info(
            Icons.check_circle_outline,
            c.t('submittedOn'),
            dateText(item.createdAt ?? item.date),
          ),
          _Info(
            Icons.radio_button_checked,
            c.t('reportStatus'),
            c.t(item.review),
          ),
          if (canDelete) ...[
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xffdc2626),
                  side: const BorderSide(color: Color(0xfffecaca)),
                ),
                onPressed: () async {
                  if (await confirmDialog(c, c.t('deleteReportConfirm')) &&
                      c.mounted) {
                    try {
                      await c.read<ReportProvider>().delete(item.id);
                      if (c.mounted) {
                        ScaffoldMessenger.of(c).showSnackBar(
                          SnackBar(content: Text(c.t('reportDeleted'))),
                        );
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
                    }
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: Text(c.t('deleteReport')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext c) {
    final p = c.watch<NotificationProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(c.t('notifications')),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await p.markAll();
              } catch (_) {
                if (c.mounted) {
                  ScaffoldMessenger.of(
                    c,
                  ).showSnackBar(SnackBar(content: Text(c.t('authNetwork'))));
                }
              }
            },
            child: Text(c.t('markRead')),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => p.load(),
        child: p.notices.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: 360,
                    child: EmptyStateWidget(c.t('noNotifications')),
                  ),
                ],
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: p.notices.length,
                separatorBuilder: (context, index) => const SizedBox(height: 4),
                itemBuilder: (c, i) {
                  final n = p.notices[i];
                  return Card(
                    color: n.read ? Colors.white : const Color(0xffeff6ff),
                    child: ListTile(
                      onTap: () async {
                        try {
                          await p.mark(n);
                        } catch (_) {
                          if (c.mounted) {
                            ScaffoldMessenger.of(c).showSnackBar(
                              SnackBar(content: Text(c.t('authNetwork'))),
                            );
                          }
                        }
                      },
                      leading: CircleAvatar(
                        backgroundColor: Colors.white,
                        child: Icon(
                          n.read
                              ? Icons.notifications_none
                              : Icons.notifications_active_outlined,
                          color: blue,
                        ),
                      ),
                      title: Text(
                        c.t(n.key),
                        style: TextStyle(
                          fontWeight: n.read
                              ? FontWeight.normal
                              : FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(c.t(n.time)),
                      trailing: n.read
                          ? null
                          : const CircleAvatar(
                              radius: 4,
                              backgroundColor: blue,
                            ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

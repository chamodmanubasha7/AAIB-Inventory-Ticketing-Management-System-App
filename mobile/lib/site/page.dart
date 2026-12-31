import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api/api_exception.dart';
import '../core/utils/files.dart';
import '../providers/auth_provider.dart';
import '../providers/providers.dart';
import '../services/push_service.dart';
import '../widgets/common.dart' show MessageView;
import 'menu.dart';
import 'routes.dart';
import 'ui.dart';

/// Changes to these addresses can change what the user may see (AFFECTS_USER in frontend/assets/js/forms.js)
final _affectsUser = RegExp('^/(settings|profile|roles|users|notification-settings|ticket-policies|maintenance/settings|auth/change-password)');

/// Pages that are one large form
const _settings = {'/settings', '/maintenance/settings', '/ticket-policies', '/profile', '/notifications/preferences'};

/// Loads the data of a page, shows the frame of the website around it and does what its buttons and filters ask for.
class PageScreen extends ConsumerStatefulWidget {
  const PageScreen(this.uri, {super.key});

  /// Address as on the website, e.g. /tickets?status=open
  final Uri uri;

  @override
  ConsumerState<PageScreen> createState() => _PageScreenState();
}

class _PageScreenState extends ConsumerState<PageScreen> implements SiteController {
  late String _path = widget.uri.path;
  late Map<String, String> _query = widget.uri.queryParameters;
  Json? _data;
  Object? _error;
  bool _loading = false;
  bool _gone = false;
  bool _opened = false;
  bool _menuOpen = false;
  final _frame = GlobalKey<ScaffoldState>();

  /// Counts the answers, so that an old one never replaces a newer one
  int _run = 0;

  /// Changes with every reload, so that forms start again with the values of the server
  int _version = 0;
  final _scroll = ScrollController();

  bool get _isForm => _path.endsWith('/create') || _path.contains('/edit') || _path == '/profile/password' || RegExp(r'^/stock/(in|out|adjust)$').hasMatch(_path);

  @override
  Site get site => Site(ref.read(sessionProvider), _path, _query, _data ?? const {});

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PageScreen old) {
    super.didUpdateWidget(old);
    if (old.uri == widget.uri) return;
    _path = widget.uri.path;
    _query = widget.uri.queryParameters;
    _data = null;
    _opened = false;
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final run = ++_run;
    final source = findRoute(_path)?.source;
    if (source == null) {
      setState(() {
        _data = const {};
        _version++;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref.read(apiProvider).get(source, _query);
      if (!mounted || run != _run) return;
      setState(() {
        _data = data;
        _loading = false;
        _version++;
      });
      if (!_opened) unawaited(_afterOpening());
    } on ApiException catch (e) {
      if (!mounted || run != _run) return;
      // What is already on the screen stays there when a refresh fails
      if (_data != null) tell(ScaffoldMessenger.of(context), e.message, error: true);
      setState(() {
        _loading = false;
        if (_data == null) _error = e;
      });
    }
  }

  Future<void> _afterOpening() async {
    _opened = true;
    final page = findRoute(_path)!.build(site);
    if (page.onOpen != null) {
      try {
        await page.onOpen!(ref.read(apiProvider));
        ref.invalidate(recordProvider(latestNotificationsPath));
      } on ApiException {
        // The page itself is shown; it is only not marked as read
      }
    }
    final location = page.redirect == null ? null : locationOf(page.redirect!);
    if (location != null && mounted) context.pushReplacement(location);
  }

  @override
  void show(Map<String, String> query) {
    _query = query;
    _load();
  }

  @override
  Future<void> reload() => _load();

  @override
  Future<void> finish(String target, Json answer) async {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final text = answer.text('message');
    if (text.isNotEmpty) tell(messenger, text);
    ref.invalidate(recordProvider(latestNotificationsPath));
    if (_affectsUser.hasMatch(target.split(' ').last)) {
      try {
        await ref.read(authProvider.notifier).reload();
      } on ApiException {
        // The change was made; the menu follows with the next start
      }
      if (!mounted) return;
    }
    final next = answer.object('data').textOrNull('redirect');
    final location = next == null ? null : locationOf(next);
    // The other open pages read their data again
    _gone = location != null;
    ref.read(dataVersionProvider.notifier).changed();
    if (location == null) return;
    final here = router.routerDelegate.currentConfiguration.matches;
    final page = Uri.parse(location);
    if (here.length > 1 && here[here.length - 2].matchedLocation == page.path) {
      router.pop();
    } else if (page.path == '$home$_path') {
      _gone = false;
      await _load();
    } else {
      unawaited(router.pushReplacement(location));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(dataVersionProvider, (_, _) {
      // A form below another page keeps what was typed
      if (!_gone && !(_isForm && !(ModalRoute.of(context)?.isCurrent ?? true))) _load();
    });
    final session = ref.watch(sessionProvider);
    final found = findRoute(_path);
    final data = _data;
    final page = found == null || data == null ? null : found.build(Site(session, _path, _query, data));
    return PopScope(
      // The back button of the phone closes the menu first
      canPop: !_menuOpen,
      onPopInvokedWithResult: (left, _) {
        if (!left) _frame.currentState?.closeDrawer();
      },
      child: Scaffold(
        key: _frame,
        onDrawerChanged: (open) => setState(() => _menuOpen = open),
        drawer: SiteMenu(_path),
        appBar: _TopBar(page?.title ?? '', _path),
        body: page == null
            ? found == null
                ? const MessageView(icon: Icons.search_off, text: 'This page does not exist.')
                : _error != null
                    ? MessageView.error(_error!, _load)
                    : const Center(child: CircularProgressIndicator())
            : SiteScope(
                controller: this,
                child: Stack(children: [
                  // Pulling down would throw away what was typed
                  if (_isForm || _settings.contains(_path)) _content(page) else RefreshIndicator(onRefresh: _load, child: _content(page)),
                  if (_loading) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 2)),
                ]),
              ),
      ),
    );
  }

  Widget _content(SitePage page) => SingleChildScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(14, 18, 14, 28 + MediaQuery.paddingOf(context).bottom),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_path != home)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                    for (final (path, text) in [(home, 'Dashboard'), ...page.back]) ...[
                      InkWell(onTap: () => openMenu(context, path), child: Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Text(text, style: const TextStyle(color: Palette.ink2, fontSize: .82 * rem)))),
                      const Padding(padding: EdgeInsets.symmetric(horizontal: 7), child: Text('/', style: TextStyle(color: Palette.ink2, fontSize: .82 * rem))),
                    ],
                    Text(page.title, style: const TextStyle(fontSize: .82 * rem)),
                  ]),
                ),
              Semantics(header: true, child: Text(page.title, style: Theme.of(context).textTheme.titleLarge)),
              if (!blank(page.intro)) Padding(padding: const EdgeInsets.only(top: 4), child: DefaultTextStyle.merge(style: const TextStyle(color: Palette.ink2), child: txt(page.intro))),
              if (page.actions.nonNulls.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: Wrap(spacing: 8, runSpacing: 8, children: [...page.actions.nonNulls])),
              const SizedBox(height: 18),
              KeyedSubtree(key: ValueKey('$_path $_version'), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...page.content.nonNulls])),
            ]),
          ),
        ),
      );
}

class _TopBar extends ConsumerStatefulWidget implements PreferredSizeWidget {
  const _TopBar(this.title, this.path);
  final String title;
  final String path;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  ConsumerState<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends ConsumerState<_TopBar> {
  late final StreamSubscription<String> _messages;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _messages = ref.read(pushServiceProvider).received.listen((title) {
      ref.invalidate(recordProvider(latestNotificationsPath));
      // Only the page in front shows it
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) tell(ScaffoldMessenger.of(context), title);
    });
    _life = AppLifecycleListener(onResume: () => ref.invalidate(recordProvider(latestNotificationsPath)));
  }

  @override
  void dispose() {
    _messages.cancel();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final unread = ref.watch(recordProvider(latestNotificationsPath)).value?.integer('unread') ?? 0;
    final canGoBack = widget.path != home && GoRouter.of(context).canPop();
    return AppBar(
      automaticallyImplyLeading: false,
      leadingWidth: canGoBack ? 88 : 52,
      leading: Row(children: [
        if (canGoBack) SizedBox(width: 40, child: IconButton(tooltip: 'Back', icon: bi_('arrow-left', size: 20), onPressed: () => context.pop())) else const SizedBox(width: 4),
        SizedBox(width: 44, child: Builder(builder: (context) => IconButton(tooltip: 'Menu', icon: bi_('list', size: 24), onPressed: () => Scaffold.of(context).openDrawer()))),
      ]),
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(session.settings.text('org_name'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: .87 * rem, fontWeight: FontWeight.w600, height: 1.3)),
        ExcludeSemantics(child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: .77 * rem, fontWeight: FontWeight.w400, color: Palette.ink2, height: 1.3))),
      ]),
      actions: [
        IconButton(tooltip: 'Scan equipment', icon: bi_('qr-code-scan', size: 19), onPressed: () => context.push('/scan')),
        IconButton(
          tooltip: unread == 0 ? 'Notifications' : 'Notifications, $unread unread',
          onPressed: () => openPath(context, 'notifications'),
          icon: Badge(isLabelVisible: unread > 0, backgroundColor: Palette.count, label: Text(unread > 99 ? '99+' : '$unread'), child: bi_('bell', size: 19)),
        ),
        PopupMenuButton<String>(
          tooltip: 'Account menu',
          offset: const Offset(0, 50),
          onSelected: (v) => v == 'logout' ? ref.read(authProvider.notifier).logout() : openPath(context, v),
          itemBuilder: (_) => [
            PopupMenuItem(enabled: false, child: Text('${session.name}\n${session.user.text('role_name')}', style: const TextStyle(color: Palette.ink2, fontSize: .82 * rem))),
            const PopupMenuDivider(),
            for (final (value, icon, text) in const [('profile', 'person', 'My profile'), ('profile/password', 'key', 'Change password'), ('profile/devices', 'phone', 'Signed-in phones'), ('logout', 'box-arrow-right', 'Log out')])
              PopupMenuItem(value: value, child: Row(spacing: 10, children: [bi_(icon), Text(text)])),
          ],
          child: Padding(padding: const EdgeInsets.fromLTRB(6, 0, 12, 0), child: Avatar(session.user)),
        ),
      ],
    );
  }
}

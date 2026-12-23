import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/app/app_preferences.dart';
import '../../../core/app/app_settings.dart';
import '../../../core/app/di.dart';
import '../../../core/app/language.dart';
import '../../../core/data/live/fleet_live.dart';
import '../../../core/data/provider/theme_provider.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/hex_route.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../../sign_in/repositories/auth_services.dart';
import '../models/section.dart';
import '../widgets/alert_banners.dart';
import '../widgets/circuit_rail.dart';
import '../widgets/command_palette.dart';
import '../widgets/section_switcher.dart';
import '../widgets/shell_scope.dart';

class ShellView extends StatefulWidget {
  const ShellView({super.key, this.initial = Section.overview});
  final Section initial;

  @override
  State<ShellView> createState() => _ShellViewState();
}

class _ShellViewState extends State<ShellView> {
  late Section _section = widget.initial;
  Offset? _origin;
  final Map<Section, GlobalKey<NavigatorState>> _navs = {for (final s in Section.values) s: GlobalKey<NavigatorState>()};
  final Map<Section, String?> _args = {};
  final Map<Section, int> _gen = {};
  bool _collapsed = false;
  final _scaffold = GlobalKey<ScaffoldState>();
  late final FleetLive _live = context.read<FleetLive>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _live.start();
    });
  }

  @override
  void dispose() {
    _live.stop();
    super.dispose();
  }

  void _go(Section s, {String? arg, Offset? origin, void Function(BuildContext)? then}) {
    _scaffold.currentState?.closeDrawer();
    if (s == _section && arg == null) {
      // tapping the current section again goes back to its first page
      _navs[s]!.currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() {
        if (arg != null || s != _section) {
          _args[s] = arg;
          _gen[s] = (_gen[s] ?? 0) + 1;
        }
        _origin = origin ?? TapOrigin.last;
        _section = s;
      });
    }
    if (then != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _navs[s]!.currentContext;
        if (ctx != null) then(ctx);
      });
    }
  }

  Future<void> _palette() async {
    final hit = await showCommandPalette(context);
    if (!mounted || hit == null) return;
    switch (hit) {
      case SectionHit(:final section):
        _go(section);
      case ScooterHit(:final id):
        _go(Section.fleet, then: (ctx) => DashNav.scooter(ctx, id));
    }
  }

  Future<void> _signOut() async {
    unawaited(AuthServices.logOut());
    AppSettings.clear();
    await instance<AppPreferences>().saveSession();
    _live.stop();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.signInRoute, (_) => false);
  }

  Widget _navigator(Section s) => Navigator(
        key: _navs[s],
        onGenerateRoute: (settings) => HexRoute(
          settings: settings,
          builder: (_) => KeyedSubtree(key: ValueKey('${s.name}-${_gen[s] ?? 0}'), child: s.page(arg: _args[s])),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final w = MediaQuery.sizeOf(context).width;
    final drawer = w < 700;
    final expanded = w >= 1200 && !_collapsed;
    final live = context.watch<FleetLive>();
    final badges = {Section.alerts: live.unreadAlerts};

    Widget rail(bool exp) => CircuitRail(
          section: _section,
          expanded: exp,
          badges: badges,
          onSelect: (s, o) => _go(s, origin: o),
          header: _RailHeader(expanded: exp, onToggle: drawer ? null : () => setState(() => _collapsed = !_collapsed)),
          footer: _RailFooter(expanded: exp, onSignOut: _signOut),
        );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): _palette,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _palette,
        for (var i = 0; i < Section.values.length; i++)
          SingleActivator(LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i), alt: true): () => _go(Section.values[i]),
      },
      child: Focus(
        autofocus: true,
        child: ShellScope(
          section: _section,
          go: (s, {arg, then}) => _go(s, arg: arg, then: then),
          child: Scaffold(
            key: _scaffold,
            backgroundColor: pal.bg,
            drawer: drawer ? Drawer(backgroundColor: Colors.transparent, width: 260, child: rail(true)) : null,
            body: Stack(children: [
              const Positioned.fill(child: CircuitBackdrop(intensity: 0.7)),
              Row(children: [
                if (!drawer) rail(expanded),
                Expanded(
                  child: Column(children: [
                    _TopBar(
                      section: _section,
                      onMenu: drawer ? () => _scaffold.currentState?.openDrawer() : null,
                      onSearch: _palette,
                      onAlerts: () => _go(Section.alerts),
                    ),
                    Expanded(
                      child: SectionSwitcher(section: _section, origin: _origin, builder: _navigator),
                    ),
                  ]),
                ),
              ]),
              AlertBanners(onOpen: (scooterId) {
                if (scooterId == null) {
                  _go(Section.alerts);
                } else {
                  _go(Section.fleet, then: (ctx) => DashNav.scooter(ctx, scooterId));
                }
              }),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RailHeader extends StatelessWidget {
  const _RailHeader({required this.expanded, this.onToggle});
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return SizedBox(
      height: 72,
      child: Row(children: [
        SizedBox(
          width: 68,
          child: Center(child: Image.asset('assets/images/logoHexabitz.png', height: 30)),
        ),
        if (expanded) ...[
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hexabitz', style: T.heading(pal.text, size: 16)),
              Text('fleet_console'.tr(), style: T.tag(pal.voltInk, size: 9.5)),
            ]),
          ),
          if (onToggle != null)
            IconButton(
              onPressed: onToggle,
              tooltip: 'collapse'.tr(),
              icon: Icon(Icons.keyboard_double_arrow_left_rounded, color: pal.textDim, size: 20),
            ),
        ],
      ]),
    );
  }
}

class _RailFooter extends StatelessWidget {
  const _RailFooter({required this.expanded, required this.onSignOut});
  final bool expanded;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final live = context.watch<FleetLive>();
    final name = AppSettings.displayName.isEmpty ? (AppSettings.user?['username'] as String? ?? '') : AppSettings.displayName;
    final initials = name.split(' ').where((e) => e.isNotEmpty).take(2).map((e) => e[0].toUpperCase()).join();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: pal.line))),
      child: Column(children: [
        if (expanded)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              const SizedBox(width: 6),
              StatusPill(
                label: live.connected ? 'live_count'.tr(args: ['${live.scooters.length}']) : 'reconnecting'.tr(),
                color: live.connected ? pal.mint : pal.copper,
              ),
            ]),
          ),
        Row(children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: ShapeDecoration(color: pal.ion.withValues(alpha: 0.18), shape: const HexBorder(pointy: true, corner: 6)),
            child: Text(initials, style: T.heading(pal.text, size: 14)),
          ),
          if (expanded) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: T.heading(pal.text, size: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('role_${AppSettings.role}'.tr(), style: T.label(pal.textDim, size: 11.5)),
              ]),
            ),
            IconButton(
              onPressed: onSignOut,
              tooltip: 'sign_out'.tr(),
              icon: Icon(Icons.logout_rounded, color: pal.textDim, size: 20),
            ),
          ],
        ]),
        if (!expanded)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: IconButton(
              onPressed: onSignOut,
              tooltip: 'sign_out'.tr(),
              icon: Icon(Icons.logout_rounded, color: pal.textDim, size: 20),
            ),
          ),
      ]),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.section, required this.onSearch, required this.onAlerts, this.onMenu});
  final Section section;
  final VoidCallback onSearch;
  final VoidCallback onAlerts;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final live = context.watch<FleetLive>();
    final theme = context.watch<ThemeProvider>();
    final narrow = MediaQuery.sizeOf(context).width < 900;
    final ar = context.locale.languageCode == 'ar';
    return Container(
      height: 68,
      padding: EdgeInsetsDirectional.only(start: onMenu != null ? 8 : 28, end: 18),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: pal.line.withValues(alpha: 0.7)))),
      child: Row(children: [
        if (onMenu != null) IconButton(onPressed: onMenu, icon: Icon(Icons.menu_rounded, color: pal.text)),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a), child: child),
            ),
            layoutBuilder: (cur, prev) => Stack(alignment: AlignmentDirectional.centerStart, children: [...prev, ?cur]),
            child: Row(key: ValueKey(section), children: [
              Icon(section.icon, size: 18, color: pal.voltInk),
              const SizedBox(width: 10),
              Flexible(child: Text(section.label.tr(), style: T.heading(pal.text, size: 16), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ),
        Pressable(
          onTap: onSearch,
          haptic: false,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: pal.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: pal.line)),
            child: Row(children: [
              Icon(Icons.search_rounded, size: 18, color: pal.textDim),
              if (!narrow) ...[
                const SizedBox(width: 8),
                Text('search_anything'.tr(), style: T.body(pal.textFaint, size: 13.5)),
                const SizedBox(width: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(6)),
                  child: Text('Ctrl K', style: T.number(pal.textDim, size: 10.5)),
                ),
              ],
            ]),
          ),
        ),
        const SizedBox(width: 10),
        if (!narrow) ...[
          StatusPill(label: live.connected ? 'live'.tr() : 'reconnecting'.tr(), color: live.connected ? pal.mint : pal.copper),
          const SizedBox(width: 10),
        ],
        HexIconButton(
          icon: Icons.translate_rounded,
          size: 40,
          tooltip: ar ? 'English' : 'العربية',
          onTap: () async {
            final l = ar ? englishLocale : arabicLocale;
            await context.setLocale(l);
            await instance<AppPreferences>().setLanguage(l.languageCode);
          },
        ),
        const SizedBox(width: 6),
        HexIconButton(
          icon: pal.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          size: 40,
          tooltip: 'theme'.tr(),
          onTap: () => theme.setMode(pal.isDark ? ThemeMode.light : ThemeMode.dark),
        ),
        const SizedBox(width: 6),
        Stack(clipBehavior: Clip.none, children: [
          HexIconButton(icon: Icons.notifications_none_rounded, size: 40, tooltip: 'nav_alerts'.tr(), onTap: onAlerts),
          if (live.unreadAlerts > 0)
            PositionedDirectional(
              top: -2,
              end: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: pal.coral, borderRadius: BorderRadius.circular(10), border: Border.all(color: pal.bg, width: 2)),
                child: Text('${live.unreadAlerts > 99 ? '99+' : live.unreadAlerts}', style: T.number(Colors.white, size: 9.5, w: FontWeight.w700)),
              ),
            ),
        ]),
      ]),
    );
  }
}

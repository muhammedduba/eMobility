import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/app/app_preferences.dart';
import '../../../core/app/app_settings.dart';
import '../../../core/app/di.dart';
import '../../../core/app/language.dart';
import '../../../core/data/provider/ble_provider.dart';
import '../../../core/data/provider/theme_provider.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../../sign_in/repositories/account_services.dart';

class PreferencesView extends StatelessWidget {
  const PreferencesView({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final theme = context.watch<ThemeProvider>();
    final ble = context.watch<BleProvider>();
    final c = AppSettings.clientModel;
    final prefs = instance<AppPreferences>();
    return AppPage(
      title: 'preferences'.tr(),
      children: [
        const SizedBox(height: 8),
        Panel(
          child: Row(children: [
            HexBadge(icon: Icons.person_rounded, color: pal.onVolt, fill: pal.volt, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c?.displayName.isNotEmpty == true ? c!.displayName : 'guest'.tr(), style: T.heading(pal.text, size: 18)),
                const SizedBox(height: 3),
                Text(c == null ? 'not_signed_in'.tr() : '@${c.username} · ${UserRole.name(c.userRole ?? 0).tr()}',
                    style: T.label(pal.textDim)),
              ]),
            ),
          ]),
        ),
        SectionLabel('appearance'.tr()),
        Row(children: [
          for (final (m, label, icon) in [
            (ThemeMode.dark, 'theme_night'.tr(), Icons.dark_mode_outlined),
            (ThemeMode.light, 'theme_paper'.tr(), Icons.light_mode_outlined),
            (ThemeMode.system, 'theme_system'.tr(), Icons.brightness_auto_outlined),
          ])
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: _Choice(label: label, icon: icon, selected: theme.mode == m, onTap: () => theme.setMode(m)),
              ),
            ),
        ]),
        SectionLabel('language'.tr()),
        Row(children: [
          for (final (l, label) in [(englishLocale, 'English'), (arabicLocale, 'العربية')])
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: _Choice(
                  label: label,
                  icon: Icons.translate_rounded,
                  selected: context.locale.languageCode == l.languageCode,
                  onTap: () async {
                    await prefs.setLanguage(l.languageCode);
                    AppSettings.language = l.languageCode;
                    if (context.mounted) await context.setLocale(l);
                  },
                ),
              ),
            ),
        ]),
        SectionLabel('connection'.tr()),
        Pressable(
          onTap: () => Navigator.of(context).pushNamed(Routes.connectionRoute),
          child: Panel(
            child: Row(children: [
              HexBadge(icon: Icons.settings_ethernet_rounded, color: pal.ion, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('mode_${AppSettings.mode.name}'.tr(), style: T.heading(pal.text, size: 15)),
                  const SizedBox(height: 2),
                  Text(AppSettings.mode == ConnectionMode.demo ? 'mode_demo_desc'.tr() : prefs.baseUrl, style: T.label(pal.textDim)),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, color: pal.textFaint),
            ]),
          ),
        ),
        SectionLabel('about'.tr()),
        Panel(
          child: Column(children: [
            _Row('app_version'.tr(), '2.0.0'),
            _Row('scooter'.tr(), AppSettings.serialNumber ?? '—'),
            _Row('link'.tr(), ble.isReady ? (ble.isSimulated ? 'linked_sim'.tr() : 'connected'.tr()) : 'disconnected'.tr()),
            _Row('ble_service'.tr(), ScooterGatt.service.substring(0, 18), last: true),
          ]),
        ),
        const SizedBox(height: 18),
        if (AppSettings.isSignedIn)
          GhostButton(
            label: 'sign_out'.tr(),
            icon: Icons.logout_rounded,
            color: pal.coral,
            onTap: () async {
              if (AppSettings.sessionId != 0) {
                showMessage(context, message: 'end_ride_first'.tr(), isError: true);
                return;
              }
              await AccountServices.logOut();
              await ble.disconnectFromDevice();
              AppSettings.clearSession();
              await prefs.saveClient(null);
              if (context.mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil(Routes.qrViewRoute, (_) => false);
              }
            },
          ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        height: 84,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? pal.volt.withValues(alpha: pal.isDark ? 0.14 : 0.25) : pal.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? pal.voltInk : pal.line, width: selected ? 1.5 : 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: selected ? pal.voltInk : pal.textDim, size: 22),
          const Spacer(),
          Text(label, style: T.label(selected ? pal.text : pal.textDim, size: 13)),
        ]),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.k, this.v, {this.last = false});
  final String k;
  final String v;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: pal.line))),
      child: Row(children: [
        Expanded(child: Text(k, style: T.body(pal.textDim))),
        Flexible(child: Text(v, style: T.number(pal.text, size: 13), overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_preferences.dart';
import '../../../core/app/app_settings.dart';
import '../../../core/app/di.dart';
import '../../../core/data/network/services/api/api_urls.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';

/// Where the app gets its backend and its scooter: the built-in demo, the
/// mock server (with the simulated BLE link), or a real scooter.
class ConnectionSettingsView extends StatefulWidget {
  const ConnectionSettingsView({super.key});

  @override
  State<ConnectionSettingsView> createState() => _ConnectionSettingsViewState();
}

class _ConnectionSettingsViewState extends State<ConnectionSettingsView> {
  final _prefs = instance<AppPreferences>();
  late ConnectionMode _mode = AppSettings.mode;
  late final _url = TextEditingController(text: _prefs.baseUrl);
  bool _testing = false;
  bool? _reachable;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _reachable = null;
    });
    try {
      final r = await Dio(BaseOptions(connectTimeout: const Duration(seconds: 5), receiveTimeout: const Duration(seconds: 5)))
          .get('${_url.text.trim().replaceAll(RegExp(r'/+$'), '')}/health');
      _reachable = r.statusCode == 200;
    } catch (_) {
      _reachable = false;
    }
    if (mounted) setState(() => _testing = false);
  }

  Future<void> _save() async {
    final changed = _mode != AppSettings.mode;
    await _prefs.setMode(_mode);
    await _prefs.setBaseUrl(_url.text.trim());
    if (changed) {
      // tokens from one backend mean nothing to another
      AppSettings.clearSession();
      await _prefs.saveClient(null);
    }
    if (mounted) {
      showMessage(context, message: 'connection_saved'.tr());
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return AppPage(
      title: 'connection'.tr(),
      subtitle: 'connection_subtitle'.tr(),
      bottom: VoltButton(label: 'save'.tr(), icon: Icons.check_rounded, onTap: _save),
      children: [
        const SizedBox(height: 8),
        for (final (m, icon) in [
          (ConnectionMode.demo, Icons.science_outlined),
          (ConnectionMode.server, Icons.dns_outlined),
          (ConnectionMode.ble, Icons.bluetooth_rounded),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Pressable(
              onTap: () => setState(() => _mode = m),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _mode == m ? pal.volt.withValues(alpha: pal.isDark ? 0.12 : 0.22) : pal.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _mode == m ? pal.voltInk : pal.line, width: _mode == m ? 1.5 : 1),
                ),
                child: Row(children: [
                  HexBadge(icon: icon, color: _mode == m ? pal.onVolt : pal.textDim, fill: _mode == m ? pal.volt : pal.surface2, size: 46),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('mode_${m.name}'.tr(), style: T.heading(pal.text, size: 15.5)),
                      const SizedBox(height: 3),
                      Text('mode_${m.name}_desc'.tr(), style: T.body(pal.textDim, size: 13)),
                    ]),
                  ),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _mode == m ? 1 : 0,
                    child: Icon(Icons.check_circle_rounded, color: pal.voltInk),
                  ),
                ]),
              ),
            ),
          ),
        AnimatedSize(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          child: _mode == ConnectionMode.demo
              ? const SizedBox(width: double.infinity)
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SectionLabel('server_address'.tr()),
                  ChargeField(controller: _url, label: ApiUrls.defaultServer, icon: Icons.link_rounded, keyboardType: TextInputType.url),
                  const SizedBox(height: 10),
                  Row(children: [
                    GhostButton(label: 'test_connection'.tr(), icon: Icons.network_check_rounded, onTap: _testing ? null : _test),
                    const SizedBox(width: 12),
                    if (_testing) const HexSpinner(size: 24),
                    if (_reachable != null)
                      Expanded(
                        child: Text(_reachable! ? 'server_ok'.tr() : 'server_unreachable'.tr(),
                            style: T.body(_reachable! ? pal.mint : pal.coral, size: 13)),
                      ),
                  ]),
                  const SizedBox(height: 10),
                  Text('server_hint'.tr(), style: T.body(pal.textDim, size: 12.5)),
                ]),
        ),
      ],
    );
  }
}

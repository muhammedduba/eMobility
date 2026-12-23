import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_preferences.dart';
import '../../../core/app/app_settings.dart';
import '../../../core/app/di.dart';
import '../../../core/app/language.dart';
import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/services/api/api_urls.dart';
import '../../../core/data/provider/theme_provider.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/kit.dart';
import '../bloc/settings_cubit.dart';
import '../repositories/settings_services.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => SettingsCubit()..load(), child: const _Body());
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<SettingsCubit>(builder: (context, c, state) => _Form(key: ValueKey(c.settings.hashCode), cubit: c, initial: c.settings));
  }
}

class _Form extends StatefulWidget {
  const _Form({super.key, required this.cubit, required this.initial});
  final SettingsCubit cubit;
  final Map<String, dynamic> initial;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final Map<String, dynamic> _v = {...widget.initial};
  late final _currency = TextEditingController(text: _v['currency'] as String? ?? 'USD');
  late final _unlock = TextEditingController(text: '${_v['unlockFee'] ?? 0.5}');
  late final _perMin = TextEditingController(text: '${_v['perMinute'] ?? 0.12}');
  bool _dirty = false;

  void _set(String k, dynamic v) => setState(() {
        _v[k] = v;
        _dirty = true;
      });

  Future<void> _save() async {
    final body = {
      ..._v,
      'currency': _currency.text.trim().toUpperCase(),
      'unlockFee': double.tryParse(_unlock.text) ?? _v['unlockFee'],
      'perMinute': double.tryParse(_perMin.text) ?? _v['perMinute'],
    };
    final r = await widget.cubit.act(context, SettingsServices.save(body), done: 'settings_saved'.tr());
    if (r != null && mounted) setState(() => _dirty = false);
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final theme = context.watch<ThemeProvider>();
    final ar = context.locale.languageCode == 'ar';
    final unlock = double.tryParse(_unlock.text) ?? 0;
    final perMin = double.tryParse(_perMin.text) ?? 0;
    Widget money(TextEditingController t, String label, String? unit) => TextField(
          controller: t,
          onChanged: (_) => setState(() => _dirty = true),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [if (unit != null) FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          style: T.number(pal.text, size: 15),
          decoration: InputDecoration(
            labelText: label,
            suffixText: unit,
            filled: true,
            fillColor: pal.surface2.withValues(alpha: 0.5),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
        );

    Widget slider(String key, String label, double min, double max, {int? div, String unit = '', Color? color}) {
      final v = ((_v[key] as num?) ?? min).toDouble().clamp(min, max);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(label, style: T.label(pal.textDim, size: 12.5))),
          Text('${v.round()}$unit', style: T.number(color ?? pal.voltInk, size: 13, w: FontWeight.w700)),
        ]),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(activeTrackColor: color ?? pal.volt, inactiveTrackColor: pal.line, thumbColor: color ?? pal.volt, trackHeight: 5),
          child: Slider(min: min, max: max, divisions: div, value: v, onChanged: (x) => _set(key, x.round())),
        ),
      ]);
    }

    final pricing = Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel('pricing'.tr()),
        Row(children: [
          SizedBox(width: 110, child: money(_currency, 'currency'.tr(), null)),
          const SizedBox(width: 10),
          Expanded(child: money(_unlock, 'unlock_fee'.tr(), _currency.text)),
          const SizedBox(width: 10),
          Expanded(child: money(_perMin, 'per_minute'.tr(), _currency.text)),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: pal.volt.withValues(alpha: pal.isDark ? 0.07 : 0.16), borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Icon(Icons.calculate_rounded, color: pal.voltInk, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'price_example'.tr(args: [(unlock + perMin * 15).toStringAsFixed(2), _currency.text]),
                style: T.body(pal.text, size: 13),
              ),
            ),
          ]),
        ),
      ]),
    );
    final limits = Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel('limits_alerts'.tr()),
        slider('defaultSpeedLimit', 'default_speed_limit'.tr(), 5, 22, div: 17, unit: ' km/h'),
        slider('lowBatteryThreshold', 'low_battery_threshold'.tr(), 5, 40, div: 35, unit: '%', color: pal.copper),
        slider('overheatThreshold', 'overheat_threshold'.tr(), 40, 80, div: 40, unit: '°C', color: pal.coral),
        slider('telemetryIntervalMs', 'telemetry_interval'.tr(), 250, 3000, div: 11, unit: ' ms', color: pal.ion),
      ]),
    );
    final sim = Panel(
      border: pal.copper.withValues(alpha: 0.4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel('simulator'.tr(), trailing: Tag('sim_only'.tr(), color: pal.copper, icon: Icons.science_rounded)),
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _v['ghostRiders'] != false,
          activeThumbColor: pal.onVolt,
          activeTrackColor: pal.volt,
          title: Text('ghost_riders'.tr(), style: T.heading(pal.text, size: 14)),
          subtitle: Text('ghost_riders_body'.tr(), style: T.body(pal.textDim, size: 12.5)),
          onChanged: (v) => _set('ghostRiders', v),
        )),
        if (_v['ghostRiders'] != false) slider('ghostRiderCount', 'ghost_rider_count'.tr(), 0, 14, div: 14),
      ]),
    );
    final look = Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel('this_browser'.tr()),
        Text('theme'.tr(), style: T.label(pal.textDim)),
        const SizedBox(height: 8),
        FilterChipBar(
          options: [('dark', 'theme_dark'.tr()), ('light', 'theme_light'.tr()), ('system', 'theme_system'.tr())],
          value: theme.mode.name,
          onChanged: (v) => theme.setMode(ThemeMode.values.byName(v)),
        ),
        const SizedBox(height: 16),
        Text('language'.tr(), style: T.label(pal.textDim)),
        const SizedBox(height: 8),
        FilterChipBar(
          options: const [('en', 'English'), ('ar', 'العربية')],
          value: ar ? 'ar' : 'en',
          onChanged: (v) async {
            final l = v == 'ar' ? arabicLocale : englishLocale;
            await context.setLocale(l);
            await instance<AppPreferences>().setLanguage(v);
          },
        ),
        const SizedBox(height: 16),
        Text('connection'.tr(), style: T.label(pal.textDim)),
        const SizedBox(height: 6),
        Row(children: [
          Icon(AppSettings.mode == ConnectionMode.demo ? Icons.memory_rounded : Icons.lan_rounded, size: 18, color: pal.ion),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppSettings.mode == ConnectionMode.demo ? 'connection_demo'.tr() : 'connection_server'.tr(args: [ApiUrls.root]),
              style: T.body(pal.text, size: 13),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Text('connection_change_hint'.tr(), style: T.label(pal.textFaint, size: 11.5)),
      ]),
    );
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    return DashPage(
      title: 'nav_settings'.tr(),
      subtitle: 'settings_sub'.tr(),
      actions: [
        AnimatedScale(
          scale: _dirty ? 1 : 0.92,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          child: VoltButton(label: 'save_changes'.tr(), icon: Icons.save_rounded, expand: false, busy: widget.cubit.state.busy, onTap: _dirty ? _save : null),
        ),
      ],
      children: [
        wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Column(children: [pricing, const SizedBox(height: 14), limits])),
                const SizedBox(width: 14),
                Expanded(child: Column(children: [sim, const SizedBox(height: 14), look])),
              ])
            : Column(children: [pricing, const SizedBox(height: 14), limits, const SizedBox(height: 14), sim, const SizedBox(height: 14), look]),
      ],
    );
  }
}

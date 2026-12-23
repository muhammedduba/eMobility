import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/live_pins.dart';
import '../../fleet/repositories/fleet_services.dart';
import '../../fleet/widgets/scooter_form.dart';
import '../../resources/routes_manager.dart';
import '../bloc/scooter_detail_cubit.dart';
import '../repositories/scooter_detail_services.dart';
import '../widgets/command_pad.dart';
import '../widgets/frame_inspector.dart';
import '../widgets/side_panels.dart';
import '../widgets/telemetry_panel.dart';

class ScooterDetailView extends StatelessWidget {
  const ScooterDetailView({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => ScooterDetailCubit(id)..load(), child: _Body(id: id));
}

class _Body extends StatefulWidget {
  const _Body({required this.id});
  final int id;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  late final FleetLive _live = context.read<FleetLive>();

  @override
  void initState() {
    super.initState();
    _live.watchFrames(widget.id);
  }

  @override
  void dispose() {
    _live.watchFrames(null);
    super.dispose();
  }

  Future<void> _command(ScooterDetailCubit c, String cmd, {int? value}) async {
    final label = cmd == 'speedLimit' ? 'cmd_speed_limit'.tr(args: ['$value']) : 'cmdlog_$cmd'.tr();
    final r = await c.act(context, FleetServices.command(widget.id, cmd, value: value), reload: false);
    setState(() => c.note(label, r != null));
  }

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<ScooterDetailCubit>(builder: (context, c, state) {
      final pal = context.pal;
      final live = context.watch<FleetLive>();
      final s = c.scooter;
      final ls = live.scooters[widget.id];
      final frame = live.lastFrame ?? s['frame'] as Map<String, dynamic>?;
      final wide = MediaQuery.sizeOf(context).width >= 1240;
      final rides = ((s['recentRides'] as List?) ?? const []).cast<Map<String, dynamic>>();
      final status = ls?.status ?? s['status'] as String? ?? '';
      final color = ls == null ? pal.textFaint : scooterColor(pal, ls);

      final main = [
        TelemetryPanel(frame: frame, live: ls),
        const SizedBox(height: 14),
        CommandPad(live: ls, busy: state.busy, log: c.log, onCommand: (cmd, {value}) => _command(c, cmd, value: value)),
        const SizedBox(height: 14),
        CellComb(cells: ((frame?['cellVolts'] as List?) ?? const []).map((e) => (e as num).toDouble()).toList()),
        const SizedBox(height: 14),
        FrameInspector(hex: live.lastFrameHex, frame: frame),
      ];
      final side = [
        Panel(padding: const EdgeInsets.all(6), child: FollowMap(live: ls, trails: live.trails, zones: const [])),
        const SizedBox(height: 14),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionLabel('details'.tr()),
            InfoLine('mac'.tr(), s['mac'] as String? ?? ''),
            InfoLine('model'.tr(), s['model'] as String? ?? '', mono: false),
            InfoLine('organization'.tr(), s['organization'] as String? ?? '', mono: false),
            InfoLine('firmware'.tr(), ls?.firmware ?? s['firmware'] as String? ?? ''),
            InfoLine('total_rides'.tr(), '${s['totalRides'] ?? 0}'),
            InfoLine('total_distance'.tr(), 'km_value'.tr(args: [(((s['totalDistanceM'] as num?) ?? 0) / 1000).toStringAsFixed(1)])),
            if (ls?.rider != null) InfoLine('rider'.tr(), ls!.rider!, mono: false),
          ]),
        ),
        const SizedBox(height: 14),
        StatusPicker(
          status: status,
          riding: ls?.rideId != null,
          onPick: (v) => c.act(context, FleetServices.setStatus(widget.id, v), done: 'status_set'.tr(args: ['status_$v'.tr()])),
        ),
        const SizedBox(height: 14),
        SimulatorTools(
          codes: c.errorCodes,
          errorCode: ls?.errorCode ?? 0,
          battery: ls?.battery ?? 0,
          onFault: (code) => c.act(context, ScooterDetailServices.injectFault(widget.id, code),
              done: code == 0 ? 'fault_cleared'.tr() : 'fault_injected'.tr(args: ['$code']), reload: false),
          onBattery: (p) => c.act(context, ScooterDetailServices.setBattery(widget.id, p), reload: false),
        ),
        const SizedBox(height: 14),
        if (s['qr'] != null) QrSticker(qr: (s['qr'] as Map).cast<String, dynamic>()),
        const SizedBox(height: 14),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionLabel('recent_rides'.tr()),
            if (rides.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text('no_rides'.tr(), style: T.body(pal.textFaint, size: 13))),
            for (final r in rides) RideRow(ride: r, onTap: () => DashNav.ride(context, (r['id'] as num).toInt())),
          ]),
        ),
      ];

      return DashPage(
        back: true,
        title: s['serialNumber'] as String? ?? '',
        subtitle: [
          if ((s['nickname'] as String? ?? '').isNotEmpty) s['nickname'] as String,
          'status_$status'.tr(),
          if (ls?.updating != null) 'updating_value'.tr(args: ['${ls!.updating!.round()}']),
        ].join(' · '),
        actions: [
          Tag((ls?.online ?? false) ? 'online'.tr() : 'offline'.tr(), color: color, icon: Icons.sensors_rounded),
          GhostButton(
            label: 'edit'.tr(),
            icon: Icons.edit_rounded,
            onTap: () async {
              final body = await showScooterForm(context, scooter: s, orgs: c.orgs);
              if (body != null && context.mounted) await c.act(context, FleetServices.update(body), done: 'saved'.tr());
            },
          ),
          GhostButton(
            label: 'delete'.tr(),
            icon: Icons.delete_outline_rounded,
            color: pal.coral,
            onTap: () async {
              final ok = await confirmDialog(context, title: 'delete_scooter_q'.tr(), body: 'delete_scooter_body'.tr(args: [s['serialNumber'] as String? ?? '']), confirm: 'delete'.tr());
              if (!ok || !context.mounted) return;
              final r = await c.act(context, FleetServices.delete(widget.id), done: 'deleted'.tr(), reload: false);
              if (r != null && context.mounted) Navigator.of(context).maybePop();
            },
          ),
        ],
        children: [
          wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: main)),
                  const SizedBox(width: 14),
                  Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: side)),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...main, const SizedBox(height: 14), ...side]),
        ],
      );
    });
  }
}

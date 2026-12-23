import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_preferences.dart';
import '../../../core/app/app_settings.dart';
import '../../../core/app/di.dart';
import '../../../core/app/ride_trail.dart';
import '../../../core/data/provider/ble_provider.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/motion/rise_in.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../blocs/main_bloc.dart';
import '../models/read_model.dart';
import '../widgets/cockpit_parts.dart';
import '../widgets/halo_speedometer.dart';
import '../widgets/lock_slider.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MainBloc()..add(StartSession(scooterId: AppSettings.scooterId)),
      child: BlocConsumer<MainBloc, MainState>(
        listenWhen: (_, s) => s is EndUserSessionSuccessfully,
        listener: (context, state) async {
          if (state is EndUserSessionSuccessfully) {
            final ble = context.read<BleProvider>();
            final gps = ble.gps;
            if (gps != null) {
              await instance<AppPreferences>().setLastParked(gps.lat, gps.lng, AppSettings.serialNumber ?? '');
            }
            await ble.disconnectFromDevice();
            await instance<AppPreferences>().clearLastScooter();
            if (!context.mounted) return;
            Navigator.of(context).pushNamedAndRemoveUntil(Routes.tripSummaryRoute, (_) => false,
                arguments: {'ride': state.ride});
          }
        },
        buildWhen: (_, s) => s.rebuildNumber == 0,
        builder: (context, state) {
          if (state is MainLoadError) {
            return Scaffold(
              backgroundColor: context.pal.bg,
              body: Stack(children: [
                const Positioned.fill(child: CircuitBackdrop()),
                Center(
                  child: MessageView(
                    icon: Icons.cloud_off_rounded,
                    title: 'session_failed'.tr(),
                    body: state.error.msg,
                    actionLabel: 'try_again_now'.tr(),
                    onAction: () =>
                        context.read<MainBloc>().add(StartSession(scooterId: AppSettings.scooterId)),
                    secondaryLabel: 'back_to_scan'.tr(),
                    onSecondary: () {
                      context.read<BleProvider>().disconnectFromDevice();
                      Navigator.of(context).pushNamedAndRemoveUntil(Routes.qrViewRoute, (_) => false);
                    },
                  ),
                ),
              ]),
            );
          }
          if (state is MainLoaded) return const HomeView();
          return LoadingView(label: state is MainLoading ? 'starting_ride'.tr() : null);
        },
      ),
    );
  }
}

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  Timer? _postTimer;
  Timer? _clock;
  bool _lockBusy = false;
  bool? _lockTarget;
  Map<String, dynamic>? _zone;
  double? _zoneCap;
  StreamSubscription? _frameSub;
  int _lastError = 0;

  @override
  void initState() {
    super.initState();
    RideTrail.start();
    final ble = context.read<BleProvider>();
    _frameSub = ble.frames.listen(_onFrame);
    _postTimer = Timer.periodic(const Duration(seconds: 5), (_) => _sendReading());
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _onFrame(ScooterFrame f) {
    final ble = context.read<BleProvider>();
    if (ble.gps != null) RideTrail.add(ble.gps!, f.currentSpeed);
    if (_lockTarget != null && f.isLocked == _lockTarget) {
      setState(() {
        _lockBusy = false;
        _lockTarget = null;
      });
    }
    if (f.errorCode != 0 && f.errorCode != _lastError) {
      HapticFeedback.heavyImpact();
    }
    _lastError = f.errorCode;
  }

  Future<LatLngD?> _position() async {
    final ble = context.read<BleProvider>();
    if (ble.isSimulated) return ble.gps;
    try {
      final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 4)));
      return LatLngD(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }

  Future<void> _sendReading() async {
    final ble = context.read<BleProvider>();
    final f = ble.frame;
    if (f == null || !mounted) return;
    final at = await _position();
    if (!mounted) return;
    context
        .read<MainBloc>()
        .add(PostRead(read: ReadModel.fromFrame(f, sessionId: AppSettings.sessionId, at: at)));
  }

  @override
  void dispose() {
    _postTimer?.cancel();
    _clock?.cancel();
    _frameSub?.cancel();
    super.dispose();
  }

  Future<void> _toggleLock(BleProvider ble, bool locked) async {
    setState(() {
      _lockBusy = true;
      _lockTarget = !locked;
    });
    await (locked ? ble.unlock() : ble.lock());
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _lockBusy) {
        setState(() {
          _lockBusy = false;
          _lockTarget = null;
        });
        showMessage(context, message: 'scooter_no_answer'.tr(), isError: true);
      }
    });
  }

  Future<void> _endRide(BleProvider ble) async {
    final ok = await confirmSheet(context,
        title: 'end_session'.tr(),
        body: 'are_you_sure_you_want_to_end_this_session'.tr(),
        confirm: 'end_and_lock'.tr(),
        icon: Icons.flag_rounded);
    if (!ok || !mounted) return;
    if (!(ble.frame?.isLocked ?? true)) {
      await ble.lock();
      await Future.delayed(const Duration(milliseconds: 500));
    }
    if (mounted) context.read<MainBloc>().add(EndUserSession());
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final ble = context.watch<BleProvider>();
    final bloc = context.read<MainBloc>();
    final f = ble.frame ?? ScooterFrame();
    final top = MediaQuery.paddingOf(context).top;
    final elapsed = DateTime.now().difference(bloc.startedAt);
    final scooterName = (bloc.scooter['nickname'] as String?)?.isNotEmpty == true
        ? bloc.scooter['nickname'] as String
        : (AppSettings.serialNumber ?? '');

    return BlocListener<MainBloc, MainState>(
      listenWhen: (_, s) => s.rebuildNumber == 1,
      listener: (context, s) {
        if (s is MainLoaded) {
          final was = _zone?['id'];
          setState(() {
            _zone = s.zone;
            _zoneCap = s.zoneCap;
          });
          if (s.zone != null && s.zone!['id'] != was && s.zone!['type'] != ZoneType.serviceArea) {
            HapticFeedback.mediumImpact();
          }
        }
      },
      child: Scaffold(
        backgroundColor: pal.bg,
        body: Stack(children: [
          const Positioned.fill(child: CircuitBackdrop()),
          ListView(
            padding: EdgeInsets.fromLTRB(18, top + 10, 18, MediaQuery.paddingOf(context).bottom + 30),
            children: [
              // header
              RiseIn(
                child: Row(children: [
                  HexIconButton(
                      icon: Icons.person_outline_rounded,
                      tooltip: 'preferences'.tr(),
                      onTap: () => Navigator.of(context).pushNamed(Routes.preferencesRoute)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(scooterName, style: T.heading(pal.text, size: 18), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      _LinkPill(ble: ble),
                    ]),
                  ),
                  HexIconButton(
                      icon: Icons.radar_rounded,
                      tooltip: 'find_scooter'.tr(),
                      onTap: () => Navigator.of(context).pushNamed(Routes.findRoute)),
                ]),
              ),
              const SizedBox(height: 10),
              _Banners(ble: ble, frame: f, zone: _zone, zoneCap: _zoneCap),
              RiseIn(
                index: 1,
                child: Center(
                  child: HaloSpeedometer(
                    speed: f.currentSpeed,
                    limit: f.fullSpeed == 0 ? f.speedLimit : f.fullSpeed,
                    braking: f.isBraking && f.currentSpeed > 2,
                    locked: f.isLocked,
                    zoneCap: _zoneCap,
                    modeLabel: ModeSwitch.label(f.mode),
                    size: MediaQuery.sizeOf(context).width.clamp(260, 360) - 40,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              RiseIn(
                index: 2,
                child: LockSlider(
                  locked: f.isLocked,
                  busy: _lockBusy,
                  enabled: ble.isReady,
                  lockedLabel: 'slide_to_unlock'.tr(),
                  unlockedLabel: 'slide_to_lock'.tr(),
                  onCommit: () => _toggleLock(ble, f.isLocked),
                ),
              ),
              const SizedBox(height: 12),
              RiseIn(
                index: 3,
                child: BatteryStrip(frame: f, onTap: () => Navigator.of(context).pushNamed(Routes.batteryViewRoute)),
              ),
              const SizedBox(height: 12),
              RiseIn(index: 4, child: ModeSwitch(mode: f.mode, onChanged: (m) => ble.setMode(m))),
              const SizedBox(height: 12),
              RiseIn(
                index: 5,
                child: Row(children: [
                  Expanded(
                    child: SpringValue(
                      value: f.isLightOn ? 1 : 0,
                      builder: (_, v, _) => ControlTile(
                        icon: f.isLightOn ? Icons.flashlight_on_rounded : Icons.flashlight_off_outlined,
                        label: 'head_light'.tr(),
                        active: f.isLightOn,
                        painter: BeamPainter(v.clamp(0, 1), pal.volt),
                        onTap: ble.toggleLight,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ControlTile(
                      icon: Icons.notifications_active_outlined,
                      label: 'ring'.tr(),
                      activeColor: pal.ion,
                      onTap: () {
                        ble.ring();
                        showMessage(context, message: 'ringing'.tr());
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ControlTile(
                      icon: Icons.tune_rounded,
                      label: 'speed_limit_short'.tr(args: [f.speedLimit.toStringAsFixed(0)]),
                      onTap: () => Navigator.of(context).pushNamed(Routes.settingsViewRoute),
                    ),
                  ),
                ]),
              ),
              SectionLabel('this_ride'.tr()),
              RiseIn(
                index: 6,
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.9,
                  children: [
                    StatTile(
                        label: 'distance_ridden'.tr(),
                        value: (f.rideMileage / 1000).toStringAsFixed(2),
                        unit: 'km'.tr(),
                        icon: Icons.route_rounded),
                    StatTile(
                        label: 'ride_time'.tr(),
                        value: _hms(elapsed),
                        icon: Icons.timer_outlined),
                    StatTile(
                        label: 'avg_speed'.tr(),
                        value: f.avgSpeed.toStringAsFixed(1),
                        unit: 'km_per_hour'.tr(),
                        icon: Icons.speed_rounded),
                    StatTile(
                        label: 'cost_so_far'.tr(),
                        value: bloc.costSoFar(elapsed).toStringAsFixed(2),
                        unit: bloc.currency,
                        icon: Icons.receipt_long_rounded,
                        color: pal.voltInk),
                  ],
                ),
              ),
              SectionLabel('scooter'.tr()),
              RiseIn(
                index: 7,
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.15,
                  children: [
                    FeatureTile(
                        icon: Icons.sensors_rounded,
                        title: 'ride_status'.tr(),
                        subtitle: '${f.mosTemp.toStringAsFixed(0)} °C · ${f.roll.toStringAsFixed(0)}°',
                        onTap: () => Navigator.of(context).pushNamed(Routes.statusViewRoute)),
                    FeatureTile(
                        icon: Icons.battery_charging_full_rounded,
                        title: 'battery'.tr(),
                        subtitle: '${f.batteryVolt.toStringAsFixed(1)} V',
                        color: pal.battery(f.batteryPercentage),
                        onTap: () => Navigator.of(context).pushNamed(Routes.batteryViewRoute)),
                    FeatureTile(
                        icon: Icons.map_outlined,
                        title: 'location'.tr(),
                        subtitle: _zone?['name'] as String? ?? 'live_map'.tr(),
                        color: pal.ion,
                        onTap: () => Navigator.of(context).pushNamed(Routes.mapViewRoute)),
                    FeatureTile(
                        icon: Icons.health_and_safety_outlined,
                        title: 'diagnostics'.tr(),
                        subtitle: f.errorCode == 0 ? 'all_good'.tr() : 'fault_code'.tr(args: ['${f.errorCode}']),
                        color: f.errorCode == 0 ? pal.mint : pal.coral,
                        onTap: () => Navigator.of(context).pushNamed(Routes.diagnosticsRoute)),
                    FeatureTile(
                        icon: Icons.settings_suggest_outlined,
                        title: 'ride_preferences'.tr(),
                        subtitle: ModeSwitch.label(f.mode),
                        onTap: () => Navigator.of(context).pushNamed(Routes.settingsViewRoute)),
                    FeatureTile(
                        icon: Icons.history_rounded,
                        title: 'my_rides'.tr(),
                        subtitle: 'history'.tr(),
                        color: pal.copper,
                        onTap: () => Navigator.of(context).pushNamed(Routes.ridesRoute)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              RiseIn(
                index: 8,
                child: GhostButton(
                  label: 'end_session'.tr(),
                  icon: Icons.flag_outlined,
                  color: pal.coral,
                  onTap: () => _endRide(ble),
                ),
              ),
            ],
          ),
        ]),
      ),
    );
  }

  static String _hms(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}' : '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

class _LinkPill extends StatelessWidget {
  const _LinkPill({required this.ble});
  final BleProvider ble;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final (label, color) = switch (ble.phase) {
      LinkPhase.ready => (ble.isSimulated ? 'linked_sim'.tr() : 'connected'.tr(), pal.mint),
      LinkPhase.reconnecting => ('reconnecting'.tr(), pal.copper),
      LinkPhase.lost || LinkPhase.failed => ('disconnected'.tr(), pal.coral),
      _ => ('connecting'.tr(), pal.ion),
    };
    return Align(alignment: AlignmentDirectional.centerStart, child: StatusPill(label: label, color: color));
  }
}

class _Banners extends StatelessWidget {
  const _Banners({required this.ble, required this.frame, required this.zone, required this.zoneCap});
  final BleProvider ble;
  final ScooterFrame frame;
  final Map<String, dynamic>? zone;
  final double? zoneCap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final items = <Widget>[];
    if (ble.phase == LinkPhase.lost || ble.phase == LinkPhase.failed) {
      items.add(_Banner(
        icon: Icons.bluetooth_disabled_rounded,
        color: pal.coral,
        text: 'link_lost_banner'.tr(),
        action: 'reconnect'.tr(),
        onTap: () => Navigator.of(context).pushNamed(Routes.pairingRoute),
      ));
    }
    if (frame.errorCode != 0) {
      items.add(_Banner(
        icon: Icons.warning_amber_rounded,
        color: ScooterErrors.isCritical(frame.errorCode) ? pal.coral : pal.copper,
        text: 'fault_banner'.tr(args: ['${frame.errorCode}']),
        action: 'check'.tr(),
        onTap: () => Navigator.of(context).pushNamed(Routes.diagnosticsRoute),
      ));
    }
    final z = zone;
    if (z != null && z['type'] != ZoneType.serviceArea) {
      final type = z['type'] as String;
      items.add(_Banner(
        icon: type == ZoneType.noRide
            ? Icons.do_not_disturb_on_outlined
            : type == ZoneType.noParking
                ? Icons.local_parking_rounded
                : Icons.slow_motion_video_rounded,
        color: type == ZoneType.slow ? pal.copper : pal.coral,
        text: switch (type) {
          ZoneType.slow => 'zone_slow'.tr(args: [z['name'] as String, (zoneCap ?? (z['speedCap'] as num)).toStringAsFixed(0)]),
          ZoneType.noRide => 'zone_no_ride'.tr(args: [z['name'] as String]),
          _ => 'zone_no_parking'.tr(args: [z['name'] as String]),
        },
      ));
    } else if (z == null && zoneCap != null) {
      items.add(_Banner(icon: Icons.fence_rounded, color: pal.coral, text: 'zone_outside'.tr()));
    }
    return AnimatedSize(
      duration: const Duration(milliseconds: 380),
      curve: EmoSprings.emphasized,
      child: Column(children: [
        for (final w in items) Padding(padding: const EdgeInsets.only(bottom: 8), child: RiseIn(child: w)),
      ]),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.color, required this.text, this.action, this.onTap});
  final IconData icon;
  final Color color;
  final String text;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: T.body(pal.text, size: 13.5))),
          if (action != null) Text(action!, style: T.label(color, size: 13)),
        ]),
      ),
    );
  }
}

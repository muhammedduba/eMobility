import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_preferences.dart';
import '../../../core/app/app_settings.dart';
import '../../../core/app/di.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/motion/rise_in.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../blocs/auth_bloc.dart';
import '../widgets/fleet_core.dart';

class SignInView extends StatelessWidget {
  const SignInView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => AuthBloc(), child: const _SignInBody());
}

class _SignInBody extends StatefulWidget {
  const _SignInBody();

  @override
  State<_SignInBody> createState() => _SignInBodyState();
}

class _SignInBodyState extends State<_SignInBody> with SingleTickerProviderStateMixin {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _url = TextEditingController(text: instance<AppPreferences>().baseUrl);
  final _form = GlobalKey<FormState>();
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  ConnectionMode _mode = AppSettings.mode;

  static const _demo = [
    ('admin', 'Admin@2026', Icons.shield_moon_rounded),
    ('ops', 'Ops@2026', Icons.engineering_rounded),
    ('campus', 'Campus@2026', Icons.apartment_rounded),
  ];

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _url.dispose();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) {
      _shake.forward(from: 0);
      return;
    }
    final prefs = instance<AppPreferences>();
    await prefs.setMode(_mode);
    if (_mode == ConnectionMode.server) await prefs.setBaseUrl(_url.text.trim());
    if (!mounted) return;
    context.read<AuthBloc>().add(SignIn(userName: _user.text.trim(), password: _pass.text));
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      backgroundColor: pal.bg,
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, s) {
          if (s is AuthError) {
            _shake.forward(from: 0);
            showMessage(context, message: s.message, isError: true);
          } else if (s is AuthDone) {
            Navigator.of(context).pushReplacementNamed(Routes.shellRoute);
          }
        },
        builder: (context, s) {
          final busy = s is AuthLoading;
          final hero = TweenAnimationBuilder<double>(
            tween: Tween(end: busy ? 1 : 0),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeInOutCubic,
            builder: (_, v, _) => FleetCore(charge: v),
          );
          final form = _buildForm(context, busy);
          return Stack(children: [
            const Positioned.fill(child: CircuitBackdrop()),
            if (wide)
              Row(children: [
                Expanded(
                  flex: 11,
                  child: Stack(children: [
                    Positioned.fill(child: hero),
                    PositionedDirectional(
                      start: 48,
                      bottom: 44,
                      end: 48,
                      child: RiseIn(
                        index: 2,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('every_scooter_live'.tr(), style: T.display(pal.text, size: 46)),
                          const SizedBox(height: 10),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: Text('hero_body'.tr(), style: T.body(pal.textDim, size: 16)),
                          ),
                        ]),
                      ),
                    ),
                  ]),
                ),
                Expanded(flex: 9, child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(40), child: form))),
              ])
            else
              ListView(padding: EdgeInsets.zero, children: [
                SizedBox(height: 300, child: hero),
                Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 40), child: form),
              ]),
          ]);
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context, bool busy) {
    final pal = context.pal;
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final v = _shake.value;
        final dx = math.sin(v * math.pi * 6) * 14 * (1 - v);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: _form,
          child: AutofillGroup(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              RiseIn(
                child: Row(children: [
                  Image.asset('assets/images/logoHexabitz.png', height: 34),
                  const SizedBox(width: 12),
                  Text('Hexabitz', style: T.heading(pal.text, size: 18)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: pal.volt, borderRadius: BorderRadius.circular(8)),
                    child: Text('FLEET', style: T.tag(pal.onVolt, size: 10)),
                  ),
                ]),
              ),
              const SizedBox(height: 28),
              RiseIn(index: 1, child: Text('fleet_control'.tr(), style: T.title(pal.text, size: 34))),
              const SizedBox(height: 8),
              RiseIn(index: 2, child: Text('sign_in_body'.tr(), style: T.body(pal.textDim))),
              const SizedBox(height: 26),
              RiseIn(
                index: 3,
                child: ChargeField(
                  controller: _user,
                  label: 'username'.tr(),
                  icon: Icons.person_rounded,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v ?? '').trim().isEmpty ? 'required'.tr() : null,
                ),
              ),
              const SizedBox(height: 14),
              RiseIn(
                index: 4,
                child: ChargeField(
                  controller: _pass,
                  label: 'password'.tr(),
                  icon: Icons.key_rounded,
                  obscure: true,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: (v) => (v ?? '').isEmpty ? 'required'.tr() : null,
                ),
              ),
              const SizedBox(height: 18),
              RiseIn(index: 5, child: _ModeSwitch(mode: _mode, onChanged: (m) => setState(() => _mode = m))),
              AnimatedSize(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                child: _mode == ConnectionMode.server
                    ? Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: ChargeField(
                          controller: _url,
                          label: 'server_url'.tr(),
                          icon: Icons.dns_rounded,
                          keyboardType: TextInputType.url,
                          validator: (v) => Uri.tryParse(v ?? '')?.hasScheme == true ? null : 'bad_url'.tr(),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: 22),
              RiseIn(index: 6, child: VoltButton(label: 'sign_in'.tr(), icon: Icons.bolt_rounded, busy: busy, onTap: _submit)),
              const SizedBox(height: 26),
              RiseIn(index: 7, child: SectionLabel('demo_accounts'.tr())),
              RiseIn(
                index: 8,
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final d in _demo)
                    Pressable(
                      onTap: () => setState(() {
                        _user.text = d.$1;
                        _pass.text = d.$2;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: pal.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: pal.line),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(d.$3, size: 16, color: pal.voltInk),
                          const SizedBox(width: 8),
                          Text(d.$1, style: T.number(pal.text, size: 13)),
                          const SizedBox(width: 6),
                          Text(d.$2, style: T.number(pal.textFaint, size: 12)),
                        ]),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});
  final ConnectionMode mode;
  final ValueChanged<ConnectionMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final items = [
      (ConnectionMode.demo, 'mode_demo'.tr(), Icons.memory_rounded),
      (ConnectionMode.server, 'mode_server'.tr(), Icons.lan_rounded),
    ];
    final i = items.indexWhere((e) => e.$1 == mode);
    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: pal.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: pal.line)),
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth / items.length;
        final rtl = Directionality.of(context) == TextDirection.rtl;
        return Stack(children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            left: rtl ? (items.length - 1 - i) * w : i * w,
            top: 0,
            bottom: 0,
            width: w,
            child: Container(decoration: BoxDecoration(color: pal.volt, borderRadius: BorderRadius.circular(12))),
          ),
          Row(children: [
            for (final it in items)
              Expanded(
                child: Pressable(
                  onTap: () => onChanged(it.$1),
                  child: Center(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(it.$3, size: 17, color: it.$1 == mode ? pal.onVolt : pal.textDim),
                      const SizedBox(width: 8),
                      Text(it.$2, style: T.label(it.$1 == mode ? pal.onVolt : pal.textDim, size: 13)),
                    ]),
                  ),
                ),
              ),
          ]),
        ]);
      }),
    );
  }
}

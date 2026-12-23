import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_settings.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../blocs/account_bloc.dart';

class SignInView extends StatelessWidget {
  const SignInView({super.key, this.serialNumber});
  final String? serialNumber;

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => AccountBloc(), child: _SignInBody(serialNumber: serialNumber));
}

class _SignInBody extends StatefulWidget {
  const _SignInBody({this.serialNumber});
  final String? serialNumber;

  @override
  State<_SignInBody> createState() => _SignInBodyState();
}

class _SignInBodyState extends State<_SignInBody> {
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  bool _register = false;

  @override
  void dispose() {
    for (final c in [_user, _pass, _first, _last]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final bloc = context.read<AccountBloc>();
    if (_register) {
      bloc.add(Register(
          userName: _user.text.trim(), password: _pass.text, firstName: _first.text.trim(), lastName: _last.text.trim()));
    } else {
      bloc.add(SignIn(userName: _user.text.trim(), password: _pass.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return BlocConsumer<AccountBloc, AccountState>(
      listener: (context, state) {
        if (state is AccountLoaded) {
          showMessage(context, message: 'welcome_name'.tr(args: [state.client.displayName]));
          Navigator.of(context).pushReplacementNamed(Routes.pairingRoute);
        } else if (state is AccountLoadError) {
          showMessage(context, message: state.error.msg, isError: true);
        }
      },
      builder: (context, state) {
        return AppPage(
          title: _register ? 'create_account'.tr() : 'sign_in_title'.tr(),
          subtitle: 'sign_in_subtitle'.tr(),
          actions: [
            HexIconButton(
              icon: Icons.settings_ethernet_rounded,
              tooltip: 'connection'.tr(),
              onTap: () => Navigator.of(context).pushNamed(Routes.connectionRoute),
            ),
          ],
          children: [
            const SizedBox(height: 14),
            if (widget.serialNumber != null) _ScooterChip(serial: widget.serialNumber!),
            const SizedBox(height: 18),
            Form(
              key: _form,
              child: AutofillGroup(
                child: Column(children: [
                  AnimatedSize(
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeOutCubic,
                    child: _register
                        ? Column(children: [
                            ChargeField(
                              controller: _first,
                              label: 'first_name'.tr(),
                              icon: Icons.badge_outlined,
                              textInputAction: TextInputAction.next,
                              validator: (v) => (v ?? '').trim().isEmpty ? 'this_field_cannot_be_empty'.tr() : null,
                            ),
                            const SizedBox(height: 12),
                            ChargeField(
                              controller: _last,
                              label: 'last_name'.tr(),
                              icon: Icons.badge_outlined,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 12),
                          ])
                        : const SizedBox(width: double.infinity),
                  ),
                  ChargeField(
                    controller: _user,
                    label: 'username'.tr(),
                    icon: Icons.alternate_email_rounded,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    validator: (v) => (v ?? '').trim().isEmpty ? 'username_is_required'.tr() : null,
                  ),
                  const SizedBox(height: 12),
                  ChargeField(
                    controller: _pass,
                    label: 'password'.tr(),
                    icon: Icons.lock_outline_rounded,
                    obscure: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    autofillHints: const [AutofillHints.password],
                    validator: (v) {
                      if ((v ?? '').isEmpty) return 'password_is_required'.tr();
                      if (v!.length < 6) return 'password_must_be_at_least_6_digits_long'.tr();
                      return null;
                    },
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 22),
            VoltButton(
              label: _register ? 'create_and_continue'.tr() : 'login'.tr(),
              icon: Icons.arrow_forward_rounded,
              busy: state is AccountLoading,
              onTap: _submit,
            ),
            const SizedBox(height: 14),
            Center(
              child: Pressable(
                onTap: () => setState(() => _register = !_register),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(_register ? 'have_account'.tr() : 'no_account'.tr(),
                      style: T.body(pal.voltInk, w: FontWeight.w500)),
                ),
              ),
            ),
            if (AppSettings.mode != ConnectionMode.ble && !_register) ...[
              const SizedBox(height: 8),
              _DemoHint(onUse: () {
                _user.text = 'rider';
                _pass.text = 'Rider@2026';
                setState(() {});
              }),
            ],
          ],
        );
      },
    );
  }
}

class _ScooterChip extends StatelessWidget {
  const _ScooterChip({required this.serial});
  final String serial;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Panel(
      glow: pal.volt,
      child: Row(children: [
        HexBadge(icon: Icons.electric_scooter_rounded, color: pal.onVolt, fill: pal.volt, size: 52),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('scooter_found'.tr(), style: T.label(pal.textDim)),
            const SizedBox(height: 4),
            Text(serial, style: T.number(pal.text, size: 17, w: FontWeight.w700)),
          ]),
        ),
        Icon(Icons.verified_rounded, color: pal.mint),
      ]),
    );
  }
}

class _DemoHint extends StatelessWidget {
  const _DemoHint({required this.onUse});
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Pressable(
      onTap: onUse,
      child: Panel(
        color: pal.surface2.withValues(alpha: 0.6),
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Icon(Icons.science_outlined, color: pal.ion, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '${'demo_account'.tr()}  ', style: T.body(pal.textDim, size: 13)),
              TextSpan(text: 'rider / Rider@2026', style: T.number(pal.text, size: 13)),
            ])),
          ),
          Text('use'.tr(), style: T.label(pal.ion)),
        ]),
      ),
    );
  }
}

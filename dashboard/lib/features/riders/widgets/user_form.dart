import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart' show UserRole;
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_settings.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/kit.dart';

/// Add or edit an account. Hands back the body for the API, or null.
Future<Map<String, dynamic>?> showUserForm(BuildContext context, {Map<String, dynamic>? user, required List<Map<String, dynamic>> orgs}) {
  final username = TextEditingController(text: user?['username'] as String? ?? '');
  final first = TextEditingController(text: user?['firstName'] as String? ?? '');
  final last = TextEditingController(text: user?['lastName'] as String? ?? '');
  final phone = TextEditingController(text: user?['phone'] as String? ?? '');
  final email = TextEditingController(text: user?['email'] as String? ?? '');
  final pass = TextEditingController();
  var role = (user?['role'] as num?)?.toInt() ?? UserRole.renter;
  int? org = (user?['organizationId'] as num?)?.toInt();
  final key = GlobalKey<FormState>();
  final roles = [
    if (AppSettings.role == UserRole.admin) UserRole.admin,
    UserRole.operator,
    UserRole.owner,
    UserRole.renter,
    if (role == UserRole.admin && AppSettings.role != UserRole.admin) UserRole.admin,
  ];
  return showDashDialog<Map<String, dynamic>>(
    context,
    width: 520,
    title: user == null ? 'add_account'.tr() : 'edit_account'.tr(),
    body: (ctx) => StatefulBuilder(
      builder: (ctx, set) => Form(
        key: key,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ChargeField(
            controller: username,
            label: 'username'.tr(),
            icon: Icons.alternate_email_rounded,
            validator: (v) => (v ?? '').trim().isEmpty ? 'required'.tr() : null,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: ChargeField(controller: first, label: 'first_name'.tr(), icon: Icons.badge_rounded)),
            const SizedBox(width: 10),
            Expanded(child: ChargeField(controller: last, label: 'last_name'.tr(), icon: Icons.badge_outlined)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: ChargeField(controller: phone, label: 'phone'.tr(), icon: Icons.phone_rounded, keyboardType: TextInputType.phone)),
            const SizedBox(width: 10),
            Expanded(child: ChargeField(controller: email, label: 'email'.tr(), icon: Icons.mail_rounded, keyboardType: TextInputType.emailAddress)),
          ]),
          const SizedBox(height: 12),
          ChargeField(
            controller: pass,
            label: user == null ? 'password'.tr() : 'new_password_optional'.tr(),
            icon: Icons.key_rounded,
            obscure: true,
            validator: (v) => user == null && (v ?? '').length < 6 ? 'password_short'.tr() : null,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: PickField<int>(
                label: 'role'.tr(),
                value: role,
                items: [for (final r in roles.toSet()) (r, 'role_$r'.tr())],
                onChanged: (v) => set(() => role = v),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PickField<int>(
                label: 'organization'.tr(),
                value: org ?? 0,
                items: [(0, 'none'.tr()), for (final o in orgs) ((o['id'] as num).toInt(), o['name'] as String)],
                onChanged: (v) => set(() => org = v == 0 ? null : v),
              ),
            ),
          ]),
          const SizedBox(height: 22),
          VoltButton(
            label: user == null ? 'add'.tr() : 'save'.tr(),
            onTap: () {
              if (!(key.currentState?.validate() ?? false)) return;
              Navigator.pop(ctx, {
                if (user != null) 'id': user['id'],
                'username': username.text.trim(),
                'firstName': first.text.trim(),
                'lastName': last.text.trim(),
                'phone': phone.text.trim(),
                'email': email.text.trim(),
                'role': role,
                'organizationId': org,
                if (pass.text.isNotEmpty) 'password': pass.text,
              });
            },
          ),
        ]),
      ),
    ),
  );
}

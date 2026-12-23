import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/kit.dart';

/// Add or edit a scooter. Hands back the body for the API, or null.
Future<Map<String, dynamic>?> showScooterForm(BuildContext context, {Map<String, dynamic>? scooter, required List<Map<String, dynamic>> orgs}) {
  final serial = TextEditingController(text: scooter?['serialNumber'] as String? ?? '');
  final nick = TextEditingController(text: scooter?['nickname'] as String? ?? '');
  final model = TextEditingController(text: scooter?['model'] as String? ?? 'Hexabitz S1');
  var org = (scooter?['organizationId'] as num?)?.toInt() ?? (orgs.isEmpty ? 1 : (orgs.first['id'] as num).toInt());
  final key = GlobalKey<FormState>();
  return showDashDialog<Map<String, dynamic>>(
    context,
    title: scooter == null ? 'add_scooter'.tr() : 'edit_scooter'.tr(),
    body: (ctx) => StatefulBuilder(
      builder: (ctx, set) => Form(
        key: key,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (scooter == null) ...[
            ChargeField(
              controller: serial,
              label: 'serial_number'.tr(),
              icon: Icons.qr_code_2_rounded,
              validator: (v) => (v ?? '').trim().isEmpty ? 'required'.tr() : null,
            ),
            const SizedBox(height: 12),
          ],
          ChargeField(controller: nick, label: 'nickname'.tr(), icon: Icons.label_rounded),
          const SizedBox(height: 12),
          ChargeField(controller: model, label: 'model'.tr(), icon: Icons.electric_scooter_rounded),
          const SizedBox(height: 12),
          if (orgs.isNotEmpty)
            PickField<int>(
              label: 'organization'.tr(),
              value: org,
              items: [for (final o in orgs) ((o['id'] as num).toInt(), o['name'] as String)],
              onChanged: (v) => set(() => org = v),
            ),
          const SizedBox(height: 22),
          VoltButton(
            label: scooter == null ? 'add'.tr() : 'save'.tr(),
            onTap: () {
              if (!(key.currentState?.validate() ?? false)) return;
              Navigator.pop(ctx, {
                if (scooter != null) 'id': scooter['id'],
                if (scooter == null) 'serialNumber': serial.text.trim(),
                'nickname': nick.text.trim(),
                'model': model.text.trim(),
                'organizationId': org,
              });
            },
          ),
        ]),
      ),
    ),
  );
}

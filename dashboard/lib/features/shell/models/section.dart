import 'package:material_ui/material_ui.dart';

import '../../alerts/view/alerts_view.dart';
import '../../firmware/view/firmware_view.dart';
import '../../fleet/view/fleet_view.dart';
import '../../organizations/view/organizations_view.dart';
import '../../overview/view/overview_view.dart';
import '../../riders/view/riders_view.dart';
import '../../rides/view/rides_view.dart';
import '../../settings/view/settings_view.dart';
import '../../zones/view/zones_view.dart';

/// The dashboard's places, in rail order.
enum Section {
  overview('nav_overview', Icons.blur_on_rounded),
  fleet('nav_fleet', Icons.electric_scooter_rounded),
  rides('nav_rides', Icons.route_rounded),
  riders('nav_riders', Icons.people_alt_rounded),
  zones('nav_zones', Icons.hexagon_outlined),
  alerts('nav_alerts', Icons.notifications_active_rounded),
  firmware('nav_firmware', Icons.memory_rounded),
  organizations('nav_orgs', Icons.apartment_rounded),
  settings('nav_settings', Icons.tune_rounded);

  const Section(this.label, this.icon);
  final String label;
  final IconData icon;

  Widget page({String? arg}) => switch (this) {
        Section.overview => const OverviewView(),
        Section.fleet => FleetView(initialFilter: arg),
        Section.rides => RidesView(initialFilter: arg),
        Section.riders => const RidersView(),
        Section.zones => const ZonesView(),
        Section.alerts => const AlertsView(),
        Section.firmware => const FirmwareView(),
        Section.organizations => const OrganizationsView(),
        Section.settings => const SettingsView(),
      };
}

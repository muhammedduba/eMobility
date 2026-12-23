import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../routes/routes.dart';
import '../services/storage_service.dart';
import '../theme/app_colors.dart';

class SideMenu extends StatelessWidget {
  const SideMenu({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Drawer(
      // key: context.read<MenuController>().scaffoldKey,
      backgroundColor: AppColors.slidMenuBackgroundColor,
      child: ListView(
        children: [
          Container(
            decoration:
                BoxDecoration(color: AppColors.slidMenuBarBackgroundColor),
            child: DrawerHeader(
              child: Image.asset(
                'assets/images/ixora_logo.png',
                color: AppColors.whiteRalColor,
              ), // Image.asset("assets/images/eco_build_logo.png"),
            ),
          ),
          //Dashbord
          DrawerListTile(
            gap: 16,
            title: "Dashboard",
            svgSrc: "assets/icons/menu_dashbord.svg",
            press: () => selectedItem(context, 0),
          ),
          //Settings
/*
          DrawerListTile(
            gap: 16,
            title: "Settings",
            svgSrc: "assets/icons/menu_setting.svg",
            press: () => selectedItem(context, 4),
          ),
*/
          DrawerListTile(
            gap: 16,
            title: "Lemnas",
            svgSrc: "assets/icons/hardware-chip.svg",
            press: () => selectedItem(context, 3),
          ),

          DrawerListTile(
            gap: 16,
            title: "Analysis",
            svgSrc: "assets/icons/menu_analysis.svg",
            press: () => selectedItem(context, 4),
          ),
          //readings
/*          DrawerListTile(
            gap: 16,
            title: "Readings",
            svgSrc: "assets/icons/menu_profile.svg",
            press: () => selectedItem(context, 5),
          ),*/
          //users
          DrawerListTile(
            gap: 16,
            title: "Users",
            svgSrc: "assets/icons/menu_profile.svg",
            press: () => selectedItem(context, 1),
          ),

          DrawerListTile(
            gap: 16,
            title: "Settings",
            svgSrc: "assets/icons/menu_setting.svg",
            press: () => selectedItem(context, 5),
          ),

          //profile
/*          DrawerListTile(
            gap: 16,
            title: "Profile",
            svgSrc: "assets/icons/menu_profile.svg",
            press: () {*/ /*29*/ /*},
          ),*/

/*          DrawerListTile(
            gap: 16,
            title: "About",
            svgSrc: "assets/icons/about.svg",
            press: () => selectedItem(context, 31),
          ),*/
          //Logout

          DrawerListTile(
            gap: 16,
            title: "Log Out",
            svgSrc: "assets/icons/logout.svg",
            press: () => selectedItem(context, 2),
          ),
        ],
      ),
    );
  }
}

class DrawerListTile extends StatelessWidget {
  const DrawerListTile({
    Key? key,
    // For selecting those three line once press "Command+D"
    required this.title,
    required this.svgSrc,
    required this.press,
    required this.gap,
  }) : super(key: key);

  final String title, svgSrc;
  final double gap;
  final VoidCallback press;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: press,
      horizontalTitleGap: gap,
      leading: SvgPicture.asset(
        svgSrc,
        color: AppColors.whiteRalColor,
        height: 16,
      ),
      title: Text(
        title,
        style: const TextStyle(color: Color.fromARGB(255, 240, 255, 250)),
      ),
    );
  }
}

class DrawerExpansionTile extends StatelessWidget {
  const DrawerExpansionTile({
    Key? key,
    // For selecting those three line once press "Command+D"
    required this.title,
    required this.svgSrc,
    required this.children,
  }) : super(key: key);

  final String title, svgSrc;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      iconColor: const Color.fromARGB(255, 240, 255, 250),
      collapsedIconColor: const Color.fromARGB(255, 240, 255, 250),
      leading: SvgPicture.asset(
        svgSrc,
        color: const Color.fromARGB(255, 240, 255, 250),
        height: 16,
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Color.fromARGB(255, 240, 255, 250),
        ),
      ),
      children: children,
    );
  }
}

void selectedItem(BuildContext context, int index) {
  Navigator.of(context).pop();
  switch (index) {
    case 0:
      Navigator.of(context).pushReplacementNamed(AppRoutes.DASHBOARD_PAGE);
      break;
    case 1:
      Navigator.of(context).pushReplacementNamed(AppRoutes.USERS_PAGE);
      break;
    case 2:
      StorageService().remove("token");
      Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.SPLASH_SCREEN_ROUTE, (Route<dynamic> route) => false);
      break;
    case 3:
      Navigator.of(context).pushReplacementNamed(AppRoutes.lemna_page);
      break;
    case 4:
      Navigator.of(context).pushReplacementNamed(AppRoutes.ANALYSIS_PAGE);
      break;
    case 5:
      Navigator.of(context).pushReplacementNamed(AppRoutes.SETTINGS_PAGE);
      break;
  }
}

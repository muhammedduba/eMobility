import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';

// void openInNewWindow(String uri, String name) {
//   if(kIsWeb) {
//     html.window.open(uri, name);
//   }
// }

// use only with web to refresh page
Future<void> launchToNewPage(String url, {bool isNewTab = true}) async {
  await launchUrl(
    Uri.parse(url),
    webOnlyWindowName: isNewTab ? '_blank' : '_self',
  );
}

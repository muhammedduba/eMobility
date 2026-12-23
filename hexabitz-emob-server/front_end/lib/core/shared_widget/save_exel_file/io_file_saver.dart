import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'adstract_save.dart';

class SaveImpl extends BaseSave {
  @override
  void save(content) async {
    if (Platform.isIOS || Platform.isAndroid) {
      Directory tempDir = await getTemporaryDirectory();
      String tempPath = tempDir.path;
      var path = '$tempPath/file.xlsx';
      final file = await File(path).create();
      await file.writeAsBytes(content);
      await Share.shareXFiles(
       [XFile(path)],
        //  mimeTypes: ["image/png"],
      );
    } else {
      //NOT running on the web! You can check for additional platforms here.
      String? selectedDirectory = await FilePicker.platform.saveFile(
          fileName: 'new file',
          allowedExtensions: ['.xlsx'],
          type: FileType.custom);

      if (selectedDirectory == null) {
        // User canceled the picker
      }
      var path = selectedDirectory;
      await File('${path!}.xlsx').writeAsBytes(content);
    }
  }
}

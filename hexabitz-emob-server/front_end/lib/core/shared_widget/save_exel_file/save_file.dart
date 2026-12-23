import 'stub_save.dart'
    if (dart.library.io) 'io_file_saver.dart'
    if (dart.library.html) 'html_file_saver.dart';

class Save {
  final SaveImpl _save;

  Save() : _save = SaveImpl();

  void save(content) {
    _save.save(content);
  }
}

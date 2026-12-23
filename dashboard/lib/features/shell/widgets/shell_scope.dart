import 'package:material_ui/material_ui.dart';

import '../models/section.dart';

/// Lets any page move the dashboard to another section.
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.section, required this.go, required super.child});

  final Section section;

  /// Switch to [section]; [arg] is a filter the page starts with, and
  /// [then] runs with that section's navigator once it is shown.
  final void Function(Section section, {String? arg, void Function(BuildContext)? then}) go;

  static ShellScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ShellScope>()!;
  static ShellScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope old) => old.section != section;
}

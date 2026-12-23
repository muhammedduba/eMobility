import 'package:easy_localization/easy_localization.dart';
import 'package:emob_front/core/public/language_manager.dart';
import 'package:flutter/material.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {

  @override
  Future<void> didChangeDependencies() async {
    context.setLocale(await getLocale());
    super.didChangeDependencies();
  }

  @override
  Widget build(BuildContext context) {
    return  Scaffold(
      appBar: AppBar(
        title: const Text("sdsd"),
      ),
    );
  }
}
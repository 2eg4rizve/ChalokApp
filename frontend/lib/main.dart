import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/app_controller.dart';
import 'core/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await AppServices.create();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppController(services)..bootstrap(),
      child: const ChalokApp(),
    ),
  );
}


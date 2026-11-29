import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_controller.dart';
import 'presentation/auth_screen.dart';
import 'presentation/home_shell.dart';
import 'theme/app_theme.dart';
import 'widgets/chalok_logo.dart';

class ChalokApp extends StatelessWidget {
  const ChalokApp({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    return MaterialApp(
      title: 'চালক',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: controller.darkMode ? ThemeMode.dark : ThemeMode.light,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: switch (controller.status) {
          AppStatus.booting => const _SplashScreen(key: ValueKey('splash')),
          AppStatus.signedOut => const AuthScreen(key: ValueKey('auth')),
          AppStatus.ready => const HomeShell(key: ValueKey('home')),
        },
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF081E1A), Color(0xFF113B32)],
            ),
          ),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ChalokLogo(size: 88, light: true),
                SizedBox(height: 28),
                SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFFFFC857),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}


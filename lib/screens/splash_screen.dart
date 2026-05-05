import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../data/db/database_helper.dart';
import 'login_screen.dart';

/// Minimal splash that matches the native launch screen.
/// Its only job is to warm up the DB, then immediately navigate.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Warm up the database while the native splash is still visible
    await DatabaseHelper.instance.database;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, anim, secondAnim) => const LoginScreen(),
        transitionsBuilder: (context, anim, secondAnim, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep the same dark background as the native splash — no visual seam
    return const Scaffold(
      backgroundColor: AppColors.background,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../core/app_theme.dart';

class SplashController extends GetxController {
  @override
  void onReady() {
    super.onReady();
    Get.find<AuthController>().routeAfterAuth();
  }
}

class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset('assets/logo.png', width: 96, height: 96),
            ),
            const SizedBox(height: 18),
            const Text('DirectBite Owner', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Restaurant partner app', style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 28),
            const SizedBox(
              height: 26,
              width: 26,
              child: CircularProgressIndicator(strokeWidth: 2.6, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

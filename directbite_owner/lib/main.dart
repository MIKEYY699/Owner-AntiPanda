import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/bindings/initial_binding.dart';
import 'app/core/app_config.dart';
import 'app/core/app_theme.dart';
import 'app/routes/app_pages.dart';
import 'app/services/appearance_service.dart';
import 'app/services/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseKey,
  );
  // Needed before the first frame, so the app opens in the right colours.
  Get.put(
    AppearanceService(await SharedPreferences.getInstance()),
    permanent: true,
  );
  runApp(const OwnerApp());
  PushService.start();
}

class OwnerApp extends StatelessWidget {
  const OwnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appearance = Get.find<AppearanceService>();
    return Obx(() {
      final dark = appearance.isDark.value;
      return GetMaterialApp(
        title: 'DirectBite Owner',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.current,
        // Dark status bar icons on light pages, and the other way round.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          ),
          child: child!,
        ),
        initialBinding: InitialBinding(),
        initialRoute: Routes.splash,
        getPages: AppPages.pages,
        defaultTransition: Transition.cupertino,
      );
    });
  }
}

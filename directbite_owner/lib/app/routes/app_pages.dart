import 'package:get/get.dart';

import '../bindings/home_binding.dart';
import '../modules/auth/login_view.dart';
import '../modules/auth/reset_password_view.dart';
import '../modules/home/home_view.dart';
import '../modules/restaurant/restaurant_form_view.dart';
import '../modules/splash/splash_view.dart';
import 'app_routes.dart';

export 'app_routes.dart';

class AppPages {
  static final pages = <GetPage<dynamic>>[
    GetPage(
      name: Routes.splash,
      page: () => const SplashView(),
      binding: BindingsBuilder(() {
        Get.put(SplashController());
      }),
    ),
    GetPage(name: Routes.login, page: () => const LoginView()),
    GetPage(name: Routes.resetPassword, page: () => const ResetPasswordView()),
    GetPage(
      name: Routes.onboarding,
      page: () => const RestaurantFormView(isNew: true),
    ),
    GetPage(
      name: Routes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
  ];
}

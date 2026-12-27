import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/restaurant_controller.dart';
import '../data/repositories/menu_repository.dart';
import '../data/repositories/offer_repository.dart';
import '../data/repositories/order_repository.dart';
import '../data/repositories/restaurant_repository.dart';
import '../widgets/notification_bell.dart';

/// Things that live for the whole time the app is open.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<RestaurantRepository>(RestaurantRepository(), permanent: true);
    Get.put<MenuRepository>(MenuRepository(), permanent: true);
    Get.put<OfferRepository>(OfferRepository(), permanent: true);
    Get.put<OrderRepository>(OrderRepository(), permanent: true);

    Get.put<RestaurantController>(
      RestaurantController(Get.find<RestaurantRepository>()),
      permanent: true,
    );
    Get.put<AuthController>(AuthController(), permanent: true);
    Get.put<NotificationService>(NotificationService(), permanent: true);
  }
}

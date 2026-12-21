import 'package:get/get.dart';

import '../controllers/home_controller.dart';
import '../controllers/menu_manager_controller.dart';
import '../controllers/offers_controller.dart';
import '../controllers/orders_controller.dart';
import '../controllers/restaurant_controller.dart';
import '../data/repositories/menu_repository.dart';
import '../data/repositories/offer_repository.dart';
import '../data/repositories/order_repository.dart';

/// Created when the main screen opens, removed when the owner signs out.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    final restaurant = Get.find<RestaurantController>();
    Get.put(HomeController());
    Get.put(OrdersController(Get.find<OrderRepository>(), restaurant));
    Get.put(MenuManagerController(Get.find<MenuRepository>(), restaurant));
    Get.put(OffersController(Get.find<OfferRepository>(), restaurant));
  }
}

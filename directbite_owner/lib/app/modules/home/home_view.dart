import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/orders_controller.dart';
import '../../core/app_colors.dart';
import '../account/account_view.dart';
import '../dashboard/dashboard_view.dart';
import '../menu/menu_view.dart';
import '../offers/offers_view.dart';
import '../orders/orders_view.dart';
import 'app_bottom_nav.dart';
import '../../widgets/motion.dart';
import '../../widgets/notification_bell.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  static const _pages = [
    DashboardView(),
    OrdersView(),
    MenuView(),
    OffersView(),
    AccountView(),
  ];

  final controller = Get.find<HomeController>();

  /// A tab is built when it is first opened, so it can be seen coming in.
  final _opened = <int>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<NotificationService>()) {
        Get.find<NotificationService>().openWaiting();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final orders = Get.find<OrdersController>();
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: Obx(() {
        final current = controller.index.value;
        _opened.add(current);
        return TabFade(
          index: current,
          child: IndexedStack(
            index: current,
            children: [
              for (final (index, page) in _pages.indexed)
                _opened.contains(index) ? page : const SizedBox.shrink(),
            ],
          ),
        );
      }),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 10),
        child: Obx(
          () => AppBottomNav(
            currentIndex: controller.index.value,
            newOrders: orders.newCount,
            onTap: (index) {
              // Or the keyboard of the last tab stays open over the next one.
              FocusManager.instance.primaryFocus?.unfocus();
              controller.changeTab(index);
            },
          ),
        ),
      ),
    );
  }
}

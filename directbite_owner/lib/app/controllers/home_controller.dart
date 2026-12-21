import 'package:get/get.dart';

class HomeController extends GetxController {
  final index = 0.obs;
  void changeTab(int i) => index.value = i;
}

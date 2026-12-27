import 'dart:async';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../core/helpers.dart';
import '../routes/app_routes.dart';
import 'restaurant_controller.dart';

/// Handles sign in / sign up / sign out and decides which screen to show.
class AuthController extends GetxController {
  final SupabaseClient _client = Supabase.instance.client;

  final isLoading = false.obs;
  final isPasswordRecovery = false.obs;
  final Rxn<User> user = Rxn<User>();
  StreamSubscription<AuthState>? _sub;

  String get email => user.value?.email ?? '';

  @override
  void onInit() {
    super.onInit();
    user.value = _client.auth.currentUser;
    _sub = _client.auth.onAuthStateChange.listen((data) {
      user.value = data.session?.user;
      if (data.event == AuthChangeEvent.passwordRecovery) {
        isPasswordRecovery.value = true;
        Get.offAllNamed(Routes.resetPassword);
        return;
      }
      if (data.event == AuthChangeEvent.signedOut) {
        isPasswordRecovery.value = false;
        Get.find<RestaurantController>().clear();
        Get.offAllNamed(Routes.login);
      }
    });
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  Future<void> signIn(String email, String password) async {
    isLoading.value = true;
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      await routeAfterAuth();
    } catch (e) {
      showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signUp(String email, String password) async {
    isLoading.value = true;
    try {
      final res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      if (res.session == null) {
        showSuccess(
          'Account created. Check your email to confirm it, then sign in.',
        );
      } else {
        await routeAfterAuth();
      }
    } catch (e) {
      showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    isLoading.value = true;
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: AppConfig.passwordResetRedirect,
      );
      showSuccess('Password reset email sent. Check your inbox.');
    } catch (e) {
      showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updatePassword(String password) async {
    isLoading.value = true;
    try {
      await _client.auth.updateUser(UserAttributes(password: password));
      isPasswordRecovery.value = false;
      showSuccess('Your password has been updated.');
      await routeAfterAuth();
    } catch (e) {
      showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  /// Signed in? -> load the restaurant, then open the right screen.
  Future<void> routeAfterAuth() async {
    if (isPasswordRecovery.value) {
      Get.offAllNamed(Routes.resetPassword);
      return;
    }
    final current = _client.auth.currentUser;
    if (current == null) {
      Get.offAllNamed(Routes.login);
      return;
    }
    if (current.isAnonymous) {
      // A guest customer session is not an owner account.
      await _client.auth.signOut();
      return;
    }
    try {
      final restaurant = await Get.find<RestaurantController>().loadMine();
      Get.offAllNamed(restaurant == null ? Routes.onboarding : Routes.home);
    } catch (e) {
      showError(e);
      Get.offAllNamed(Routes.login);
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}

import 'dart:async';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/helpers.dart';
import '../data/models/menu_models.dart';
import '../data/repositories/menu_repository.dart';
import 'restaurant_controller.dart';

/// Add / edit / delete categories and dishes.
class MenuManagerController extends GetxController {
  MenuManagerController(this._repo, this._restaurant);

  final MenuRepository _repo;
  final RestaurantController _restaurant;

  final categories = <MenuCategoryModel>[].obs;
  final items = <MenuItemModel>[].obs;
  final isLoading = true.obs;
  final isSaving = false.obs;
  final selectedCategoryId = ''.obs; // empty = show everything

  RealtimeChannel? _channel;
  Timer? _reloadDebounce;

  String get _rid => _restaurant.id ?? '';

  @override
  void onReady() {
    super.onReady();
    _listen();
    load();
  }

  @override
  void onClose() {
    _reloadDebounce?.cancel();
    final channel = _channel;
    if (channel != null) _repo.unsubscribe(channel);
    super.onClose();
  }

  void _listen() {
    if (_rid.isEmpty) return;
    _channel = _repo.subscribe(_rid, onChange: _scheduleReload);
  }

  void _scheduleReload() {
    _reloadDebounce?.cancel();
    _reloadDebounce = Timer(
      const Duration(milliseconds: 700),
      () => load(silent: true),
    );
  }

  Future<void> load({bool silent = false}) async {
    if (_rid.isEmpty) {
      isLoading.value = false;
      return;
    }
    if (!silent) isLoading.value = true;
    try {
      final cats = await _repo.fetchCategories(_rid);
      final dishes = await _repo.fetchItems(_rid);
      categories.assignAll(cats);
      items.assignAll(dishes);
      if (selectedCategoryId.value.isNotEmpty &&
          !cats.any((c) => c.id == selectedCategoryId.value)) {
        selectedCategoryId.value = '';
      }
    } catch (e) {
      showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  List<MenuItemModel> get visibleItems => selectedCategoryId.value.isEmpty
      ? items.toList()
      : items.where((i) => i.categoryId == selectedCategoryId.value).toList();

  String categoryName(String id) {
    final i = categories.indexWhere((c) => c.id == id);
    return i == -1 ? '' : categories[i].label;
  }

  // ---------- categories ----------
  Future<bool> addCategory(String label) async {
    isSaving.value = true;
    try {
      await _repo.addCategory({
        'restaurant_id': _rid,
        'label': label.trim(),
        'sort_order': categories.length,
      });
      await load(silent: true);
      return true;
    } catch (e) {
      showError(e);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<bool> renameCategory(MenuCategoryModel category, String label) async {
    isSaving.value = true;
    try {
      await _repo.updateCategory(category.id, {'label': label.trim()});
      await load(silent: true);
      return true;
    } catch (e) {
      showError(e);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> deleteCategory(MenuCategoryModel category) async {
    try {
      await _repo.deleteCategory(category.id);
      await load(silent: true);
    } catch (e) {
      showError(e);
    }
  }

  // ---------- dishes ----------
  Future<bool> saveItem({
    MenuItemModel? existing,
    required String name,
    required String description,
    required int price,
    int? promoPrice,
    required String image,
    required String categoryId,
    required String stock,
    required bool popular,
    required bool vegetarian,
    required List<MenuOptionModel> sizes,
    required List<MenuOptionModel> addOns,
  }) async {
    isSaving.value = true;
    try {
      final data = <String, dynamic>{
        'category_id': categoryId,
        'name': name.trim(),
        'description': description.trim(),
        'price': price,
        'promo_price': promoPrice,
        'image': image.trim(),
        'alt': name.trim(),
        'stock': stock,
        'popular': popular,
        'dietary': MenuItemModel.withVegetarian(
          existing?.dietary ?? const [],
          vegetarian,
        ),
        'sizes': sizes.map((option) => option.toMap()).toList(),
        'add_ons': addOns.map((option) => option.toMap()).toList(),
      };
      if (existing == null) {
        await _repo.addItem({
          ...data,
          'restaurant_id': _rid,
          'sort_order': items.length,
        });
      } else {
        await _repo.updateItem(existing.id, data);
      }
      await load(silent: true);
      return true;
    } catch (e) {
      showError(e);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<String?> uploadImage({
    required String fileName,
    required Uint8List bytes,
    required String? contentType,
  }) async {
    final restaurantId = _rid;
    if (restaurantId.isEmpty) {
      showError(
        Exception('Your restaurant could not be found. Please try again.'),
      );
      return null;
    }

    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : 'jpg';
    const allowedExtensions = {'jpg', 'jpeg', 'png', 'webp', 'heic', 'gif'};
    final safeExtension = allowedExtensions.contains(extension)
        ? extension
        : 'jpg';
    final mimeType = contentType?.startsWith('image/') == true
        ? contentType!
        : switch (safeExtension) {
            'png' => 'image/png',
            'webp' => 'image/webp',
            'heic' => 'image/heic',
            'gif' => 'image/gif',
            _ => 'image/jpeg',
          };
    final path =
        '$restaurantId/${DateTime.now().microsecondsSinceEpoch}.$safeExtension';

    try {
      return await _repo.uploadImage(path, bytes, mimeType);
    } catch (e) {
      showError(e);
      return null;
    }
  }

  Future<void> toggleSoldOut(MenuItemModel item) async {
    try {
      await _repo.updateItem(item.id, {'stock': item.soldOut ? 'in' : 'out'});
      await load(silent: true);
    } catch (e) {
      showError(e);
    }
  }

  Future<void> deleteItem(MenuItemModel item) async {
    try {
      await _repo.deleteItem(item.id);
      await load(silent: true);
    } catch (e) {
      showError(e);
    }
  }
}

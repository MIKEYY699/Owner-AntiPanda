import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/menu_manager_controller.dart';
import '../../core/app_theme.dart';
import '../../core/helpers.dart';
import '../../data/models/menu_models.dart';
import '../../widgets/common_widgets.dart';
import 'menu_item_form_view.dart';

class MenuView extends StatefulWidget {
  const MenuView({super.key});

  @override
  State<MenuView> createState() => _MenuViewState();
}

class _MenuViewState extends State<MenuView> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MenuManagerController>();

    return Scaffold(
      appBar: buildAppBar(
        title: 'Menu',
        showBack: false,
        actions: [
          IconButton(
            tooltip: 'Manage categories',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => _openCategories(controller),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'menu-add-dish',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add dish'),
        onPressed: () {
          if (controller.categories.isEmpty) {
            showError(
              'Add a category first (for example "Mains"), then add dishes to it.',
            );
            _openCategories(controller);
          } else {
            Get.to(() => const MenuItemFormView());
          }
        },
      ),
      body: Obx(() {
        if (controller.isLoading.value &&
            controller.items.isEmpty &&
            controller.categories.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }
        if (controller.categories.isEmpty) {
          return EmptyState(
            icon: Icons.restaurant_menu,
            title: 'Your menu is empty',
            message: 'Start by adding a category like "Starters" or "Mains", then add your dishes.',
            actionLabel: 'Add a category',
            onAction: () => _openCategories(controller),
          );
        }
        final query = _searchQuery;
        final shown = controller.visibleItems.where((item) {
          if (query.isEmpty) return true;
          return item.name.toLowerCase().contains(query) ||
              item.description.toLowerCase().contains(query) ||
              controller
                  .categoryName(item.categoryId)
                  .toLowerCase()
                  .contains(query);
        }).toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                controller: _searchController,
                decoration: inputDeco('Search dishes', icon: Icons.search)
                    .copyWith(
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                onChanged: (value) =>
                    setState(() => _searchQuery = value.trim().toLowerCase()),
              ),
            ),
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _chip(
                    'All',
                    controller.selectedCategoryId.value.isEmpty,
                    () => controller.selectedCategoryId.value = '',
                  ),
                  for (final c in controller.categories)
                    _chip(
                      c.label,
                      controller.selectedCategoryId.value == c.id,
                      () => controller.selectedCategoryId.value = c.id,
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => controller.load(silent: true),
                child: shown.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: 360,
                            child: EmptyState(
                              icon: Icons.fastfood_outlined,
                              title: query.isEmpty
                                  ? 'No dishes here yet'
                                  : 'No matching dishes',
                              message: query.isEmpty
                                  ? 'Tap "Add dish" to create your first one.'
                                  : 'Try another dish name, description, or category.',
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: shown.length,
                        itemBuilder: (context, i) => _ItemTile(item: shown[i]),
                      ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }

  // ---------- categories sheet ----------
  void _openCategories(MenuManagerController controller) {
    Get.bottomSheet(
      Container(
        constraints: BoxConstraints(maxHeight: Get.height * 0.7),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Categories',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Group your dishes, for example Starters, Mains, Drinks.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: Obx(
                () => ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in controller.categories)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          c.label,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () =>
                                  _categoryDialog(controller, existing: c),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.danger,
                              ),
                              onPressed: () async {
                                final ok = await confirmDialog(
                                  'Delete "${c.label}"?',
                                  'All dishes inside this category will be deleted too.',
                                );
                                if (ok) controller.deleteCategory(c);
                              },
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => _categoryDialog(controller),
              icon: const Icon(Icons.add),
              label: const Text('Add category'),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  Future<void> _categoryDialog(
    MenuManagerController controller, {
    MenuCategoryModel? existing,
  }) async {
    final text = TextEditingController(text: existing?.label ?? '');
    final saved = await Get.dialog<bool>(
      AlertDialog(
        title: Text(existing == null ? 'New category' : 'Rename category'),
        content: TextField(
          controller: text,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: inputDeco('Name', hint: 'Mains'),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: text.text.trim().isNotEmpty),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final label = text.text.trim();
    if (saved != true) return;
    if (existing == null) {
      await controller.addCategory(label);
    } else {
      await controller.renameCategory(existing, label);
    }
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item});

  final MenuItemModel item;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MenuManagerController>();

    StatusPill? stockPill;
    if (item.stock == 'out') {
      stockPill = const StatusPill(
        text: 'Sold out',
        color: AppColors.danger,
        background: AppColors.dangerSoft,
      );
    } else if (item.stock == 'low') {
      stockPill = const StatusPill(
        text: 'Low stock',
        color: AppColors.warning,
        background: AppColors.warningSoft,
      );
    }

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      onTap: () => Get.to(() => MenuItemFormView(item: item)),
      child: Row(
        children: [
          if (item.image.isNotEmpty) ...[
            NetImage(url: item.image, width: 64, height: 64),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (item.popular)
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Icon(
                          Icons.local_fire_department,
                          size: 16,
                          color: AppColors.warning,
                        ),
                      ),
                  ],
                ),
                if (item.description.isNotEmpty)
                  Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (item.hasDiscount) ...[
                      Text(
                        money(item.promoPrice!),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        money(item.price),
                        style: const TextStyle(
                          color: AppColors.muted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ] else
                      Text(
                        money(item.price),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    const Spacer(),
                    if (stockPill != null) stockPill,
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'edit') {
                Get.to(() => MenuItemFormView(item: item));
              } else if (v == 'stock') {
                controller.toggleSoldOut(item);
              } else if (v == 'delete') {
                final ok = await confirmDialog(
                  'Delete "${item.name}"?',
                  'This cannot be undone.',
                );
                if (ok) controller.deleteItem(item);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(
                value: 'stock',
                child: Text(item.soldOut ? 'Back in stock' : 'Mark sold out'),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete',
                  style: TextStyle(color: AppColors.danger),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

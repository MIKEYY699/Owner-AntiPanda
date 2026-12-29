import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/menu_manager_controller.dart';
import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../data/models/menu_models.dart';
import '../../widgets/app_search_field.dart';
import '../../widgets/choice_pill.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/net_image.dart';
import '../../widgets/tab_page.dart';
import '../../widgets/top_bar.dart';
import 'categories_sheet.dart';
import 'menu_item_form_view.dart';
import 'starter_categories.dart';
import '../../widgets/motion.dart';

/// Dishes by category. Tap one to edit it; the switch marks it sold out.
class MenuView extends StatefulWidget {
  const MenuView({super.key});

  @override
  State<MenuView> createState() => _MenuViewState();
}

class _MenuViewState extends State<MenuView> {
  final _menu = Get.find<MenuManagerController>();
  final _search = TextEditingController();
  bool _soldOutOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openCategories() => showSheet(const CategoriesSheet());

  void _addDish([String? categoryId]) =>
      Get.to<void>(() => MenuItemFormView(categoryId: categoryId));

  void _showCategory(String id) {
    setState(() => _soldOutOnly = false);
    _menu.selectedCategoryId.value = id;
  }

  Future<void> _addStarters(List<String> labels) async {
    for (final label in labels) {
      if (!await _menu.addCategory(label)) return;
    }
  }

  bool _matches(MenuItemModel item, String query) => [
    item.name,
    item.description,
    _menu.categoryName(item.categoryId),
  ].join(' ').toLowerCase().contains(query);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final noCategories = _menu.categories.isEmpty;
      final loading =
          _menu.isLoading.value && _menu.items.isEmpty && noCategories;
      return TabPage(
        title: 'Menu',
        actions: [
          if (!noCategories) ...[
            TopBarButton(label: 'Add dish', onTap: _addDish),
          ],
        ],
        child: FadeSwap(
          fill: true,
          child: loading
              ? const LoadingList(key: ValueKey('loading'))
              : noCategories
              ? RefreshList(
                  key: const ValueKey('start'),
                  onRefresh: () => _menu.load(silent: true),
                  itemCount: 1,
                  itemBuilder: (_, _) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Reveal(
                      child: StarterCategories(
                        saving: _menu.isSaving.value,
                        onAdd: _addStarters,
                        onOther: () => editCategory(_menu),
                      ),
                    ),
                  ),
                )
              : KeyedSubtree(key: const ValueKey('dishes'), child: _dishes()),
        ),
      );
    });
  }

  Widget _dishes() {
    final query = _search.text.trim().toLowerCase();
    final selected = _menu.selectedCategoryId.value;
    final soldOut = _menu.items.where((item) => item.soldOut).length;
    final soldOutOnly = _soldOutOnly && soldOut > 0;
    final shown = (soldOutOnly ? _menu.items : _menu.visibleItems)
        .where((item) => !soldOutOnly || item.soldOut)
        .where((item) => query.isEmpty || _matches(item, query))
        .toList();

    // One flat list of categories and dishes, so long menus stay smooth.
    final rows = <Object>[];
    if (query.isEmpty && !soldOutOnly) {
      for (final category in _menu.categories) {
        if (selected.isNotEmpty && category.id != selected) continue;
        rows
          ..add(category)
          ..addAll(shown.where((item) => item.categoryId == category.id));
      }
    } else {
      rows.addAll(shown);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: AppSearchField(
            controller: _search,
            hint: 'Search dishes',
            onChanged: (_) => setState(() {}),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(left: 16, right: 8),
                child: Row(
                  spacing: 8,
                  children: [
                    ChoicePill(
                      label: 'All',
                      selected: selected.isEmpty && !soldOutOnly,
                      onTap: () => _showCategory(''),
                    ),
                    if (soldOut > 0)
                      ChoicePill(
                        label: 'Sold out',
                        trailing: Text('$soldOut'),
                        selected: soldOutOnly,
                        onTap: () => setState(() => _soldOutOnly = true),
                      ),
                    for (final category in _menu.categories)
                      ChoicePill(
                        label: category.label,
                        selected: selected == category.id && !soldOutOnly,
                        onTap: () => _showCategory(category.id),
                      ),
                  ],
                ),
              ),
            ),
            TextButton(
              onPressed: _openCategories,
              child: const Text('Edit', semanticsLabel: 'Edit categories'),
            ),
            const SizedBox(width: 6),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          // Another category starts at the top and comes in again.
          child: RevealScope(
            key: ValueKey('$selected $soldOutOnly'),
            child: RefreshList(
              onRefresh: () => _menu.load(silent: true),
              itemCount: rows.isEmpty ? 1 : rows.length,
              itemBuilder: (context, i) {
                if (rows.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No matching dishes',
                      message: 'Try another name or category.',
                    ),
                  );
                }
                final row = rows[i];
                if (row is MenuCategoryModel) {
                  return Reveal(
                    key: ValueKey('category ${row.id}'),
                    id: 'category ${row.id}',
                    index: i,
                    child: _CategoryTitle(
                      category: row,
                      dishes: shown
                          .where((item) => item.categoryId == row.id)
                          .length,
                      first: i == 0,
                      onAdd: () => _addDish(row.id),
                    ),
                  );
                }
                row as MenuItemModel;
                return Reveal(
                  key: ValueKey(row.id),
                  id: row.id,
                  index: i,
                  child: _DishRow(
                    item: row,
                    divider: i > 0 && rows[i - 1] is MenuItemModel,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryTitle extends StatelessWidget {
  const _CategoryTitle({
    required this.category,
    required this.dishes,
    required this.first,
    required this.onAdd,
  });

  final MenuCategoryModel category;
  final int dishes;
  final bool first;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, first ? 6 : 20, 6, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: category.label,
                    children: [
                      if (dishes > 0)
                        TextSpan(text: '  $dishes', style: AppText.detail),
                    ],
                  ),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (dishes > 0)
                IconButton(
                  tooltip: 'Add a dish to ${category.label}',
                  onPressed: onAdd,
                  icon: Icon(Icons.add_rounded, color: AppColors.primary),
                ),
            ],
          ),
          if (dishes == 0)
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 10),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text('Add a dish to ${category.label}'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DishRow extends StatelessWidget {
  const _DishRow({required this.item, required this.divider});

  final MenuItemModel item;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final note = item.soldOut
        ? 'Sold out'
        : item.stock == 'low'
        ? 'Low stock'
        : item.popular
        ? 'Popular'
        : null;
    return Column(
      children: [
        if (divider) const Divider(indent: 98, endIndent: 16),
        InkWell(
          onTap: () => Get.to<void>(() => MenuItemFormView(item: item)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
            child: Row(
              children: [
                AnimatedOpacity(
                  duration: Motion.of(context),
                  opacity: item.soldOut ? 0.5 : 1,
                  child: NetImage(
                    url: item.image,
                    width: 68,
                    height: 68,
                    radius: 14,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: item.soldOut
                            ? AppText.name.copyWith(
                                color: AppColors.mutedForeground,
                              )
                            : AppText.name,
                      ),
                      if (item.description.isNotEmpty)
                        Text(
                          item.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.detail,
                        ),
                      FadeSwap(
                        child: Text.rich(
                          key: ValueKey(note),
                          TextSpan(
                            children: [
                              TextSpan(
                                text: money(
                                  item.hasDiscount
                                      ? item.promoPrice!
                                      : item.price,
                                ),
                                style: TextStyle(
                                  color: AppColors.foreground,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (item.hasDiscount) ...[
                                const TextSpan(text: '  '),
                                TextSpan(
                                  text: money(item.price),
                                  style: const TextStyle(
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              ],
                              if (note != null)
                                TextSpan(
                                  text: ' · $note',
                                  style: item.stock == 'in'
                                      ? null
                                      : TextStyle(
                                          color: item.soldOut
                                              ? AppColors.destructive
                                              : AppColors.warning,
                                          fontWeight: FontWeight.w700,
                                        ),
                                ),
                            ],
                          ),
                          style: AppText.detail.copyWith(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  label: '${item.name} available',
                  child: Switch(
                    value: !item.soldOut,
                    onChanged: (_) =>
                        Get.find<MenuManagerController>().toggleSoldOut(item),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

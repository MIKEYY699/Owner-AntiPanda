import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/menu_manager_controller.dart';
import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../data/models/menu_models.dart';
import '../../widgets/app_sheet_scaffold.dart';
import '../../widgets/icon_tile.dart';

class CategoriesSheet extends StatelessWidget {
  const CategoriesSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final menu = Get.find<MenuManagerController>();
    return AppSheetScaffold(
      title: 'Categories',
      subtitle: 'Groups on your menu, like Starters, Mains and Drinks.',
      onClose: () => Navigator.of(context).pop(),
      bodyPadding: const EdgeInsets.fromLTRB(0, 4, 0, 8),
      body: Obx(
        () => Column(
          children: [
            for (final (index, category) in menu.categories.indexed) ...[
              if (index > 0) const Divider(indent: 70, endIndent: 20),
              _row(menu, category),
            ],
          ],
        ),
      ),
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => editCategory(menu),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Add category'),
          ),
        ),
      ),
    );
  }

  Widget _row(MenuManagerController menu, MenuCategoryModel category) {
    final dishes = menu.items
        .where((item) => item.categoryId == category.id)
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
      child: Row(
        children: [
          const IconTile(Icons.restaurant_menu_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category.label, style: AppText.name),
                Text(plural(dishes, 'dish', 'dishes'), style: AppText.detail),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Rename ${category.label}',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: () => editCategory(menu, category),
          ),
          IconButton(
            tooltip: 'Delete ${category.label}',
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: AppColors.destructive,
            ),
            onPressed: () async {
              final ok = await confirmDialog(
                'Delete "${category.label}"?',
                dishes == 0
                    ? 'This category has no dishes.'
                    : 'Its ${plural(dishes, 'dish', 'dishes')} will be '
                          'deleted too. This cannot be undone.',
              );
              if (ok) await menu.deleteCategory(category);
            },
          ),
        ],
      ),
    );
  }
}

/// Asks for a name, then adds or renames a category.
Future<void> editCategory(
  MenuManagerController menu, [
  MenuCategoryModel? category,
]) async {
  final label = await Get.dialog<String>(
    CurrentTheme(builder: (_) => _CategoryDialog(label: category?.label)),
  );
  if (label == null) return;
  if (category == null) {
    await menu.addCategory(label);
  } else {
    await menu.renameCategory(category, label);
  }
}

/// Answers with the new name, or with null.
class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({this.label});

  final String? label;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final _name = TextEditingController(text: widget.label);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.label == null ? 'New category' : 'Rename category'),
      content: TextField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'Mains'),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: const ButtonStyle(
            minimumSize: WidgetStatePropertyAll(Size(0, 44)),
          ),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

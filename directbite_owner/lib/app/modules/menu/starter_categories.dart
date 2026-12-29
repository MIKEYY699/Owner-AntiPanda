import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/choice_pill.dart';
import '../../widgets/form_page.dart';

/// The first step of an empty menu: pick its categories from a short list.
class StarterCategories extends StatefulWidget {
  const StarterCategories({
    super.key,
    required this.saving,
    required this.onAdd,
    required this.onOther,
  });

  final bool saving;
  final ValueChanged<List<String>> onAdd;
  final VoidCallback onOther;

  @override
  State<StarterCategories> createState() => _StarterCategoriesState();
}

class _StarterCategoriesState extends State<StarterCategories> {
  // In the order they usually have on a menu, whatever is tapped first.
  static const _choices = [
    'Starters', 'Mains', 'BBQ', 'Karahi', 'Biryani', 'Burgers', 'Pizza', //
    'Breads', 'Sides', 'Desserts', 'Drinks',
  ];

  final _picked = <String>{};

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 16,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.restaurant_menu_rounded,
                size: 22,
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'What is on your menu?',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Pick the categories you need. You add your dishes to them next, '
            'and can change everything later.',
            style: AppText.detail,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final label in _choices)
                ChoicePill(
                  label: label,
                  selected: _picked.contains(label),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  onTap: () => setState(() {
                    if (!_picked.remove(label)) _picked.add(label);
                  }),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (_picked.isEmpty)
            const FilledButton(
              onPressed: null,
              child: Text('Pick at least one'),
            )
          else
            PrimaryButton(
              label: 'Add ${plural(_picked.length, 'category', 'categories')}',
              loading: widget.saving,
              onPressed: () =>
                  widget.onAdd(_choices.where(_picked.contains).toList()),
            ),
          const SizedBox(height: 4),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: widget.saving ? null : widget.onOther,
            child: const Text('Type my own'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/menu_manager_controller.dart';
import '../../core/app_colors.dart';
import '../../core/helpers.dart';
import '../../data/models/menu_models.dart';
import '../../widgets/choice_pill.dart';
import '../../widgets/form_page.dart';
import '../../widgets/photo_field.dart';
import '../../widgets/segment_tabs.dart';

class MenuItemFormView extends StatefulWidget {
  const MenuItemFormView({super.key, this.item, this.categoryId});

  final MenuItemModel? item; // null = adding a new dish

  /// Where a new dish goes, unless the owner picks another one.
  final String? categoryId;

  @override
  State<MenuItemFormView> createState() => _MenuItemFormViewState();
}

class _MenuItemFormViewState extends State<MenuItemFormView> {
  final _formKey = GlobalKey<FormState>();
  final MenuManagerController _menu = Get.find<MenuManagerController>();

  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _promo = TextEditingController();
  final _image = TextEditingController();
  final _sizes = <_OptionFields>[];
  final _addOns = <_OptionFields>[];
  String _categoryId = '';
  String _stock = 'in';
  bool _popular = false;
  bool _vegetarian = false;
  bool _uploading = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _name.text = item.name;
      _description.text = item.description;
      _price.text = '${item.price}';
      _promo.text = item.promoPrice == null ? '' : '${item.promoPrice}';
      _image.text = item.image;
      _categoryId = item.categoryId;
      _stock = item.stock;
      _popular = item.popular;
      _vegetarian = item.isVegetarian;
      _sizes.addAll(item.sizes.map(_OptionFields.fromOption));
      _addOns.addAll(item.addOns.map(_OptionFields.fromOption));
    } else if (widget.categoryId != null) {
      _categoryId = widget.categoryId!;
    } else if (_menu.selectedCategoryId.value.isNotEmpty) {
      _categoryId = _menu.selectedCategoryId.value;
    } else if (_menu.categories.isNotEmpty) {
      _categoryId = _menu.categories.first.id;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _price, _promo, _image]) {
      c.dispose();
    }
    for (final option in [..._sizes, ..._addOns]) {
      option.dispose();
    }
    super.dispose();
  }

  void _clearForm() {
    _formKey.currentState?.reset();
    _name.clear();
    _description.clear();
    _price.clear();
    _promo.clear();
    _image.clear();
    for (final option in [..._sizes, ..._addOns]) {
      option.dispose();
    }
    _sizes.clear();
    _addOns.clear();
    setState(() {
      _stock = 'in';
      _popular = false;
      _vegetarian = false;
      // keep the selected category so adding multiple dishes is faster
      if (_categoryId.isEmpty && _menu.categories.isNotEmpty) {
        _categoryId = _menu.selectedCategoryId.value.isNotEmpty
            ? _menu.selectedCategoryId.value
            : _menu.categories.first.id;
      }
    });
  }

  Future<void> _save({bool addAnother = false}) async {
    if (!validateForm(_formKey)) return;
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    final promoText = _promo.text.trim();
    final ok = await _menu.saveItem(
      existing: widget.item,
      name: name,
      description: _description.text,
      price: int.parse(_price.text.trim()),
      promoPrice: promoText.isEmpty ? null : int.parse(promoText),
      image: _image.text,
      categoryId: _categoryId,
      stock: _stock,
      popular: _popular,
      vegetarian: _vegetarian,
      sizes: _toOptions(_sizes),
      addOns: _toOptions(_addOns),
    );
    if (!ok || !mounted) return;
    showSuccess(
      _isEdit ? '$name saved' : '$name added to your menu',
      bottom: addAnother ? 136 : 96,
    );
    if (addAnother) {
      _clearForm();
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete(MenuItemModel item) async {
    final ok = await confirmDialog(
      'Delete "${item.name}"?',
      'Customers will no longer see it. This cannot be undone.',
    );
    if (!ok) return;
    await _menu.deleteItem(item);
    final gone = !_menu.items.any((other) => other.id == item.id);
    if (gone && mounted) Navigator.of(context).pop();
  }

  List<MenuOptionModel> _toOptions(List<_OptionFields> fields) => fields
      .where((option) => option.name.text.trim().isNotEmpty)
      .map(
        (option) => MenuOptionModel(
          name: option.name.text.trim(),
          price: int.parse(option.price.text.trim()),
        ),
      )
      .toList();

  String? _optionNameError(_OptionFields option, String? value) {
    if (option.price.text.trim().isNotEmpty && (value ?? '').trim().isEmpty) {
      return 'Enter a name';
    }
    return null;
  }

  String? _optionPriceError(_OptionFields option, String? value) {
    final name = option.name.text.trim();
    final price = (value ?? '').trim();
    if (name.isEmpty && price.isEmpty) return null;
    final parsed = int.tryParse(price);
    if (parsed == null || parsed < 0) return 'Enter a valid price';
    return null;
  }

  Widget _optionEditor(
    IconData icon,
    String title,
    String detail,
    String hint,
    String addLabel,
    List<_OptionFields> options,
  ) => FormCard(
    icon: icon,
    title: title,
    detail: detail,
    children: [
      for (final option in options)
        Padding(
          key: ObjectKey(option),
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: option.name,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(hintText: hint),
                  validator: (value) => _optionNameError(option, value),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: NumberField(
                  controller: option.price,
                  prefix: 'Rs',
                  validator: (value) => _optionPriceError(option, value),
                ),
              ),
              IconButton(
                tooltip: 'Remove',
                onPressed: () => setState(() {
                  options.remove(option);
                  option.dispose();
                }),
                icon: Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: AppColors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: OutlinedButton.icon(
          onPressed: () => setState(() => options.add(_OptionFields())),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(addLabel),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Obx(() {
      final saving = _menu.isSaving.value || _uploading;
      return FormPage(
        title: _isEdit ? 'Edit dish' : 'Add dish',
        formKey: _formKey,
        onBack: () => Navigator.of(context).pop(),
        saveLabel: _isEdit ? 'Save changes' : 'Add dish',
        saving: saving,
        onSave: _save,
        secondary: _isEdit
            ? null
            : TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: saving ? null : () => _save(addAnother: true),
                child: const Text('Save and add another'),
              ),
        children: [
          FormCard(
            icon: Icons.photo_camera_outlined,
            title: 'Photo',
            detail: 'Optional. Dishes with a photo are easier to choose.',
            children: [
              PhotoField(
                url: _image,
                onUploading: (value) => setState(() => _uploading = value),
              ),
            ],
          ),
          FormCard(
            icon: Icons.restaurant_rounded,
            title: 'About the dish',
            children: [
              Labeled(
                'Name',
                child: TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'Chicken Karahi'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Enter the dish name' : null,
                ),
              ),
              Labeled(
                'Description',
                optional: true,
                child: TextFormField(
                  controller: _description,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'What is in it, and how many it serves',
                  ),
                ),
              ),
              Labeled(
                'Category',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final category in _menu.categories)
                      ChoicePill(
                        label: category.label,
                        selected: _categoryId == category.id,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        onTap: () => setState(() => _categoryId = category.id),
                      ),
                  ],
                ),
              ),
            ],
          ),
          FormCard(
            icon: Icons.payments_outlined,
            title: 'Price',
            children: [
              FieldPair(
                Labeled(
                  'Price',
                  child: NumberField(
                    controller: _price,
                    prefix: 'Rs',
                    validator: (v) {
                      final price = int.tryParse((v ?? '').trim());
                      return price == null || price <= 0
                          ? 'Enter a price'
                          : null;
                    },
                  ),
                ),
                Labeled(
                  'Discount price',
                  optional: true,
                  child: NumberField(
                    controller: _promo,
                    prefix: 'Rs',
                    validator: (v) {
                      final text = (v ?? '').trim();
                      if (text.isEmpty) return null;
                      final promo = int.tryParse(text);
                      final price = int.tryParse(_price.text.trim());
                      if (promo == null || promo <= 0) return 'Enter a number';
                      if (price != null && promo >= price) {
                        return 'Must be below the price';
                      }
                      return null;
                    },
                  ),
                ),
              ),
              Labeled(
                'Availability',
                child: SegmentTabs<String>(
                  options: const {
                    'in': 'In stock',
                    'low': 'Low',
                    'out': 'Sold out',
                  },
                  selected: _stock,
                  onChanged: (value) => setState(() => _stock = value),
                ),
              ),
            ],
          ),
          FormCard(
            icon: Icons.sell_outlined,
            title: 'Labels',
            detail: 'Help customers find this dish.',
            children: [
              SwitchRow(
                title: 'Popular',
                detail: 'Customers see a Popular label',
                value: _popular,
                onChanged: (value) => setState(() => _popular = value),
              ),
              SwitchRow(
                title: 'Vegetarian',
                detail: 'Shown when customers filter for vegetarian dishes',
                value: _vegetarian,
                onChanged: (value) => setState(() => _vegetarian = value),
              ),
            ],
          ),
          _optionEditor(
            Icons.straighten_rounded,
            'Sizes',
            'Optional. Customers choose one.',
            'Large',
            'Add size',
            _sizes,
          ),
          _optionEditor(
            Icons.add_circle_outline_rounded,
            'Add-ons',
            'Optional. Customers can add these to the dish.',
            'Extra cheese',
            'Add add-on',
            _addOns,
          ),
          if (item != null)
            DeleteButton(label: 'Delete dish', onPressed: () => _delete(item)),
        ],
      );
    });
  }
}

class _OptionFields {
  _OptionFields()
    : name = TextEditingController(),
      price = TextEditingController();

  _OptionFields.fromOption(MenuOptionModel option)
    : name = TextEditingController(text: option.name),
      price = TextEditingController(text: '${option.price}');

  final TextEditingController name;
  final TextEditingController price;

  void dispose() {
    name.dispose();
    price.dispose();
  }
}

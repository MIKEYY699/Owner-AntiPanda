import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../controllers/menu_manager_controller.dart';
import '../../core/app_theme.dart';
import '../../core/helpers.dart';
import '../../data/models/menu_models.dart';
import '../../widgets/common_widgets.dart';

class MenuItemFormView extends StatefulWidget {
  const MenuItemFormView({super.key, this.item});

  final MenuItemModel? item; // null = adding a new dish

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
  bool _isUploadingPhoto = false;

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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final promoText = _promo.text.trim();
    final ok = await _menu.saveItem(
      existing: widget.item,
      name: _name.text,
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
    if (_isEdit) {
      await showSavedDialog(
        title: 'Dish updated',
        message: '"${_name.text.trim()}" has been updated successfully.',
        buttonLabel: 'Done',
      );
      Get.back();
    } else {
      final savedName = _name.text.trim();
      _clearForm();
      await showSavedDialog(
        title: 'Dish added',
        message: '"$savedName" was saved to your menu.',
        buttonLabel: 'Add another',
      );
    }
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

  Future<void> _uploadPhoto() async {
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (selected == null || !mounted) return;

      setState(() => _isUploadingPhoto = true);
      final url = await _menu.uploadImage(
        fileName: selected.name,
        bytes: await selected.readAsBytes(),
        contentType: selected.mimeType,
      );
      if (url != null && mounted) {
        setState(() => _image.text = url);
      }
    } catch (e) {
      showError(e);
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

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

  Widget _optionEditor(String title, List<_OptionFields> options) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title),
        for (final option in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: option.name,
                    textCapitalization: TextCapitalization.words,
                    decoration: inputDeco(
                      'Name',
                      hint: title == 'Sizes' ? 'Large' : 'Extra cheese',
                    ),
                    validator: (value) => _optionNameError(option, value),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: option.price,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: inputDeco('Price', prefixText: 'Rs '),
                    validator: (value) => _optionPriceError(option, value),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove $title option',
                  onPressed: () => setState(() {
                    options.remove(option);
                    option.dispose();
                  }),
                  icon: const Icon(
                    Icons.remove_circle_outline,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => options.add(_OptionFields())),
            icon: const Icon(Icons.add),
            label: Text('Add ${title == 'Sizes' ? 'size' : 'add-on'}'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(title: _isEdit ? 'Edit dish' : 'Add dish'),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: inputDeco(
                  'Dish name',
                  icon: Icons.fastfood_outlined,
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter the dish name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: inputDeco(
                  'Description (optional)',
                  hint: 'What makes it special?',
                ),
              ),
              const SectionTitle('Category'),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final c in _menu.categories)
                    ChoiceChip(
                      label: Text(c.label),
                      selected: _categoryId == c.id,
                      onSelected: (_) => setState(() => _categoryId = c.id),
                    ),
                ],
              ),
              const SectionTitle('Price'),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: inputDeco('Price', prefixText: 'Rs '),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        return (n == null || n <= 0) ? 'Enter a price' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _promo,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: inputDeco(
                        'Discount price',
                        hint: 'optional',
                        prefixText: 'Rs ',
                      ),
                      validator: (v) {
                        final text = (v ?? '').trim();
                        if (text.isEmpty) return null;
                        final promo = int.tryParse(text);
                        final price = int.tryParse(_price.text.trim());
                        if (promo == null || promo <= 0) {
                          return 'Enter a number';
                        }
                        if (price != null && promo >= price) {
                          return 'Must be below price';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SectionTitle('Availability'),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'in', label: Text('In stock')),
                    ButtonSegment(value: 'low', label: Text('Low')),
                    ButtonSegment(value: 'out', label: Text('Sold out')),
                  ],
                  selected: {_stock},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _stock = s.first),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Popular dish'),
                subtitle: const Text('Highlight it with a flame badge'),
                value: _popular,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _popular = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Vegetarian'),
                subtitle: const Text(
                  'Customers can filter the menu to vegetarian dishes',
                ),
                value: _vegetarian,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _vegetarian = v),
              ),
              _optionEditor('Sizes', _sizes),
              _optionEditor('Add-ons', _addOns),
              const SectionTitle('Photo'),
              TextFormField(
                controller: _image,
                keyboardType: TextInputType.url,
                decoration: inputDeco(
                  'Photo link (optional)',
                  hint: 'https://...',
                  icon: Icons.link,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _isUploadingPhoto ? null : _uploadPhoto,
                icon: _isUploadingPhoto
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  _isUploadingPhoto
                      ? 'Uploading photo...'
                      : 'Upload from phone',
                ),
              ),
              if (_image.text.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                NetImage(
                  url: _image.text.trim(),
                  width: double.infinity,
                  height: 160,
                  radius: 14,
                ),
              ],
              const SizedBox(height: 24),
              Obx(
                () => PrimaryButton(
                  label: _isEdit ? 'Save changes' : 'Add dish',
                  loading: _menu.isSaving.value || _isUploadingPhoto,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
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

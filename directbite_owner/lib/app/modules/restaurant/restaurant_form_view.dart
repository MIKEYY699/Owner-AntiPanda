import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/menu_manager_controller.dart';
import '../../controllers/restaurant_controller.dart';
import '../../core/app_theme.dart';
import '../../core/helpers.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common_widgets.dart';

/// Used twice: first-time setup (isNew = true) and "Edit restaurant" (isNew = false).
class RestaurantFormView extends StatefulWidget {
  const RestaurantFormView({super.key, required this.isNew});

  final bool isNew;

  @override
  State<RestaurantFormView> createState() => _RestaurantFormViewState();
}

class _RestaurantFormViewState extends State<RestaurantFormView> {
  static const _cuisineChoices = [
    'BBQ & Grill', 'Desi', 'Biryani', 'Burgers', 'Pizza', 'Italian',
    'Chinese', 'Fast Food', 'Desserts', 'Breakfast', 'Drinks',
  ];

  final _formKey = GlobalKey<FormState>();
  final RestaurantController _rc = Get.find<RestaurantController>();

  final _name = TextEditingController();
  final _zones = TextEditingController();
  final _fee = TextEditingController(text: '99');
  final _minOrder = TextEditingController(text: '500');
  final _etaMin = TextEditingController(text: '25');
  final _etaMax = TextEditingController(text: '40');
  final _opens = TextEditingController();
  final _closes = TextEditingController();
  final _image = TextEditingController();
  final _offer = TextEditingController();
  final List<String> _cuisines = [];
  int _tier = 2;
  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    final r = _rc.restaurant.value;
    if (!widget.isNew && r != null) {
      _name.text = r.name;
      _zones.text = r.zones.join(', ');
      _fee.text = '${r.deliveryFee}';
      _minOrder.text = '${r.minOrder}';
      _etaMin.text = '${r.etaMin}';
      _etaMax.text = '${r.etaMax}';
      _opens.text = r.opensAt ?? '';
      _closes.text = r.closesAt;
      _image.text = r.image;
      _offer.text = r.offer ?? '';
      _cuisines.addAll(r.cuisines);
      _tier = r.priceTier;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _zones, _fee, _minOrder, _etaMin, _etaMax, _opens, _closes, _image, _offer]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _split(String text) =>
      text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  Future<void> _pickTime(TextEditingController controller) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 11, minute: 0),
    );
    if (picked != null) setState(() => controller.text = formatTimeOfDay(picked));
  }

  Future<void> _uploadPhoto() async {
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (selected == null || !mounted) return;
      setState(() => _isUploadingPhoto = true);
      final url = await Get.find<MenuManagerController>().uploadImage(
        fileName: selected.name,
        bytes: await selected.readAsBytes(),
        contentType: selected.mimeType,
      );
      if (url != null && mounted) setState(() => _image.text = url);
    } catch (e) {
      showError(e);
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  String? _number(String? v) => int.tryParse((v ?? '').trim()) == null ? 'Enter a number' : null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_cuisines.isEmpty) {
      showError('Please choose at least one cuisine.');
      return;
    }
    final etaMin = int.parse(_etaMin.text.trim());
    final etaMax = int.parse(_etaMax.text.trim());
    if (etaMax < etaMin) {
      showError('Maximum delivery time must be bigger than the minimum.');
      return;
    }
    final data = <String, dynamic>{
      'name': _name.text.trim(),
      'alt': _name.text.trim(),
      'cuisines': _cuisines,
      'zones': _split(_zones.text),
      'delivery_fee': int.parse(_fee.text.trim()),
      'min_order': int.parse(_minOrder.text.trim()),
      'eta_min': etaMin,
      'eta_max': etaMax,
      'price_tier': _tier,
      'image': _image.text.trim(),
      'closes_at': _closes.text.trim(),
      'opens_at': _opens.text.trim().isEmpty ? null : _opens.text.trim(),
      'offer': _offer.text.trim().isEmpty ? null : _offer.text.trim(),
    };
    final ok = await _rc.saveRestaurant(data, isNew: widget.isNew);
    if (!ok) return;
    if (widget.isNew) {
      Get.offAllNamed(Routes.home);
    } else {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(
        title: widget.isNew ? 'Set up your restaurant' : 'Edit restaurant',
        showBack: !widget.isNew,
        actions: [
          if (widget.isNew)
            TextButton(
              onPressed: () => Get.find<AuthController>().signOut(),
              child: const Text('Sign out'),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              if (widget.isNew)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Tell customers about your restaurant. You can change all of this later.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: inputDeco('Restaurant name', icon: Icons.storefront_outlined),
                validator: (v) => (v ?? '').trim().length < 2 ? 'Enter the restaurant name' : null,
              ),
              const SectionTitle('Cuisine'),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final c in _cuisineChoices)
                    FilterChip(
                      label: Text(c),
                      selected: _cuisines.contains(c),
                      onSelected: (on) => setState(() {
                        if (on) {
                          _cuisines.add(c);
                        } else {
                          _cuisines.remove(c);
                        }
                      }),
                    ),
                ],
              ),
              const SectionTitle('Delivery'),
              TextFormField(
                controller: _zones,
                decoration: inputDeco('Areas you deliver to',
                    hint: 'Gulberg III, Model Town', icon: Icons.place_outlined),
                validator: (v) => _split(v ?? '').isEmpty ? 'Add at least one area' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _fee,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: inputDeco('Delivery fee', prefixText: 'Rs '),
                      validator: _number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _minOrder,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: inputDeco('Minimum order', prefixText: 'Rs '),
                      validator: _number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _etaMin,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: inputDeco('Fastest (min)'),
                      validator: _number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _etaMax,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: inputDeco('Slowest (min)'),
                      validator: _number,
                    ),
                  ),
                ],
              ),
              const SectionTitle('Opening hours'),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _opens,
                      readOnly: true,
                      onTap: () => _pickTime(_opens),
                      decoration: inputDeco('Opens (optional)', icon: Icons.schedule),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _closes,
                      readOnly: true,
                      onTap: () => _pickTime(_closes),
                      decoration: inputDeco('Closes', icon: Icons.schedule),
                      validator: (v) => (v ?? '').trim().isEmpty ? 'Pick a time' : null,
                    ),
                  ),
                ],
              ),
              const SectionTitle('Price level'),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('Rs')),
                    ButtonSegment(value: 2, label: Text('Rs Rs')),
                    ButtonSegment(value: 3, label: Text('Rs Rs Rs')),
                  ],
                  selected: {_tier},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _tier = s.first),
                ),
              ),
              const SectionTitle('Photo and highlight'),
              TextFormField(
                controller: _image,
                keyboardType: TextInputType.url,
                decoration: inputDeco('Photo link (optional)',
                    hint: 'https://...', icon: Icons.image_outlined),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              // Photos are stored per restaurant, so it has to exist first.
              if (widget.isNew)
                const Text(
                  'You can upload a photo from your phone after creating the restaurant, in Settings.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                )
              else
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
                    _isUploadingPhoto ? 'Uploading photo...' : 'Upload from phone',
                  ),
                ),
              if (_image.text.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                NetImage(url: _image.text.trim(), width: double.infinity, height: 160, radius: 14),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _offer,
                decoration: inputDeco('Headline offer (optional)',
                    hint: 'Free dessert on orders above Rs 2000', icon: Icons.local_offer_outlined),
              ),
              const SizedBox(height: 24),
              Obx(() => PrimaryButton(
                    label: widget.isNew ? 'Create restaurant' : 'Save changes',
                    loading: _rc.isSaving.value || _isUploadingPhoto,
                    onPressed: _save,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

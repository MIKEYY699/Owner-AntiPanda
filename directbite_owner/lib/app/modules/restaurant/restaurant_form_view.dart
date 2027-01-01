import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/restaurant_controller.dart';
import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../routes/app_routes.dart';
import '../../services/service_area.dart';
import '../../widgets/choice_pill.dart';
import '../../widgets/form_page.dart';
import '../../widgets/map_picker.dart';
import '../../widgets/photo_field.dart';
import '../../widgets/segment_tabs.dart';
import '../../widgets/step_lines.dart';

enum RestaurantSection {
  basics('Name and cuisine'),
  location('Location'),
  delivery('Delivery'),
  tax('GST'),
  hours('Opening hours'),
  photo('Photo and offer');

  const RestaurantSection(this.title);

  final String title;
}

/// First-time setup asks one section after another. Later on, each section is
/// a page of its own, opened from Account.
class RestaurantFormView extends StatefulWidget {
  const RestaurantFormView.setup({super.key}) : section = null;

  const RestaurantFormView.edit(RestaurantSection this.section, {super.key});

  /// Null during setup.
  final RestaurantSection? section;

  @override
  State<RestaurantFormView> createState() => _RestaurantFormViewState();
}

class _RestaurantFormViewState extends State<RestaurantFormView> {
  static const _cuisineChoices = [
    'BBQ & Grill',
    'Desi',
    'Biryani',
    'Burgers',
    'Pizza',
    'Italian',
    'Chinese',
    'Fast Food',
    'Desserts',
    'Breakfast',
    'Drinks',
  ];

  /// Photos are stored per restaurant, so that section comes after setup.
  static const _steps = [
    (
      RestaurantSection.basics,
      Icons.storefront_rounded,
      'Tell customers who you are',
    ),
    (RestaurantSection.location, Icons.place_rounded, 'Where are you?'),
    (
      RestaurantSection.delivery,
      Icons.delivery_dining_rounded,
      'How do you deliver?',
    ),
    (
      RestaurantSection.tax,
      Icons.receipt_long_rounded,
      'How much GST do you add?',
    ),
    (RestaurantSection.hours, Icons.schedule_rounded, 'When are you open?'),
  ];

  final _formKeys = {
    for (final section in RestaurantSection.values)
      section: GlobalKey<FormState>(),
  };
  final RestaurantController _rc = Get.find<RestaurantController>();

  final _name = TextEditingController();
  LatLng? _place;
  final _fee = TextEditingController(text: '99');
  final _minOrder = TextEditingController(text: '500');
  final _etaMin = TextEditingController(text: '25');
  final _etaMax = TextEditingController(text: '40');

  /// Empty at first, so that the owner really chooses.
  final _tax = TextEditingController();
  final _opens = TextEditingController();
  final _closes = TextEditingController();
  final _image = TextEditingController();
  final _offer = TextEditingController();
  final List<String> _cuisines = [];
  int _tier = 2;
  int _step = 0;
  bool _uploading = false;

  bool get _isSetup => widget.section == null;
  RestaurantSection get _section => widget.section ?? _steps[_step].$1;

  @override
  void initState() {
    super.initState();
    final r = _rc.restaurant.value;
    if (_isSetup || r == null) return;
    _name.text = r.name;
    _place = r.place;
    _fee.text = '${r.deliveryFee}';
    _minOrder.text = '${r.minOrder}';
    _etaMin.text = '${r.etaMin}';
    _etaMax.text = '${r.etaMax}';
    _tax.text = '${r.taxPercent}';
    _opens.text = r.opensAt ?? '';
    _closes.text = r.closesAt;
    _image.text = r.image;
    _offer.text = r.offer ?? '';
    _cuisines.addAll(r.cuisines);
    _tier = r.priceTier;
  }

  @override
  void dispose() {
    for (final c in [
      _name, _fee, _minOrder, _etaMin, _etaMax, //
      _tax, _opens, _closes, _image, _offer,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _data(RestaurantSection section) => switch (section) {
    RestaurantSection.basics => {
      'name': _name.text.trim(),
      'alt': _name.text.trim(),
      'cuisines': _cuisines.toList(),
      'price_tier': _tier,
    },
    RestaurantSection.location => {
      'lat': _place!.latitude,
      'lng': _place!.longitude,
      // Every restaurant delivers in the whole town.
      'zones': [ServiceArea.current.value.name],
    },
    RestaurantSection.delivery => {
      'delivery_fee': int.parse(_fee.text.trim()),
      'min_order': int.parse(_minOrder.text.trim()),
      'eta_min': int.parse(_etaMin.text.trim()),
      'eta_max': int.parse(_etaMax.text.trim()),
    },
    RestaurantSection.tax => {'tax_percent': int.parse(_tax.text.trim())},
    RestaurantSection.hours => {
      'opens_at': _opens.text.trim().isEmpty ? null : _opens.text.trim(),
      'closes_at': _closes.text.trim(),
    },
    RestaurantSection.photo => {
      'image': _image.text.trim(),
      'offer': _offer.text.trim().isEmpty ? null : _offer.text.trim(),
    },
  };

  Future<void> _next() async {
    if (!validateForm(_formKeys[_section]!)) return;
    FocusScope.of(context).unfocus();
    if (_isSetup && _step < _steps.length - 1) {
      setState(() => _step++);
      return;
    }
    final saved = await _rc.saveRestaurant({
      for (final section in _isSetup ? RestaurantSection.values : [_section])
        ..._data(section),
    }, isNew: _isSetup);
    if (!saved || !mounted) return;
    if (_isSetup) {
      Get.offAllNamed(Routes.home);
    } else {
      // Not Get.back, which would only close the "saved" message.
      Navigator.of(context).pop();
    }
  }

  void _previous() {
    FocusScope.of(context).unfocus();
    setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    final last = !_isSetup || _step == _steps.length - 1;
    return PopScope(
      canPop: !_isSetup || _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _previous();
      },
      child: Obx(
        () => FormPage(
          title: _isSetup ? 'Set up your restaurant' : _section.title,
          formKey: _formKeys[_section]!,
          onBack: !_isSetup
              ? () => Navigator.of(context).pop()
              : _step > 0
              ? _previous
              : null,
          actions: [
            if (_isSetup && _step == 0)
              TextButton(
                onPressed: Get.find<AuthController>().signOut,
                child: const Text('Sign out'),
              ),
          ],
          header: _isSetup ? _progress() : null,
          saveLabel: !last
              ? 'Continue'
              : _isSetup
              ? 'Create restaurant'
              : 'Save changes',
          saving: _rc.isSaving.value || _uploading,
          onSave: _next,
          children: switch (_section) {
            RestaurantSection.basics => _basics(),
            RestaurantSection.location => _location(),
            RestaurantSection.delivery => _delivery(),
            RestaurantSection.tax => _gst(),
            RestaurantSection.hours => _hours(),
            RestaurantSection.photo => _photo(),
          },
        ),
      ),
    );
  }

  Widget _progress() {
    final (_, icon, question) = _steps[_step];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Column(
        children: [
          StepLines(count: _steps.length, done: _step),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primaryFill,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 26, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Step ${_step + 1} of ${_steps.length}',
                      style: AppText.detail,
                    ),
                    Text(
                      question,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _basics() => [
    FormCard(
      icon: Icons.badge_outlined,
      title: 'Name',
      children: [
        Labeled(
          'Restaurant name',
          child: TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Haveli Karahi Point'),
            validator: (v) => (v ?? '').trim().length < 2
                ? 'Enter the restaurant name'
                : null,
          ),
        ),
      ],
    ),
    FormCard(
      icon: Icons.ramen_dining_outlined,
      title: 'Cuisine',
      detail: 'Choose all that fit. Customers search by these.',
      children: [
        FormField<List<String>>(
          validator: (_) =>
              _cuisines.isEmpty ? 'Choose at least one cuisine' : null,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  // A cuisine set by DirectBite may not be in the list.
                  for (final cuisine in {..._cuisineChoices, ..._cuisines})
                    ChoicePill(
                      label: cuisine,
                      selected: _cuisines.contains(cuisine),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      onTap: () {
                        setState(() {
                          if (!_cuisines.remove(cuisine)) {
                            _cuisines.add(cuisine);
                          }
                        });
                        if (field.hasError) field.validate();
                      },
                    ),
                ],
              ),
              if (field.hasError) _FieldError(field.errorText!),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ],
    ),
    FormCard(
      icon: Icons.payments_outlined,
      title: 'Prices',
      detail: 'Compared with other restaurants near you.',
      children: [
        SegmentTabs<int>(
          options: const {1: 'Low', 2: 'Medium', 3: 'High'},
          selected: _tier,
          onChanged: (tier) => setState(() => _tier = tier),
        ),
        const SizedBox(height: 12),
      ],
    ),
  ];

  List<Widget> _location() => [
    FormCard(
      icon: Icons.place_outlined,
      title: 'Your place on the map',
      detail:
          'DirectBite is only for ${ServiceArea.current.value.name}. Your '
          'restaurant must be inside the town, and delivers all over it.',
      children: [
        MapField(
          title: 'Where is your restaurant?',
          place: _place,
          onChanged: (place) => setState(() => _place = place),
        ),
        const SizedBox(height: 14),
      ],
    ),
  ];

  List<Widget> _delivery() => [
    FormCard(
      icon: Icons.payments_outlined,
      title: 'Costs',
      children: [
        FieldPair(
          Labeled(
            'Delivery fee',
            child: NumberField(
              controller: _fee,
              prefix: 'Rs',
              validator: _number,
            ),
          ),
          Labeled(
            'Minimum order',
            child: NumberField(
              controller: _minOrder,
              prefix: 'Rs',
              validator: _number,
            ),
          ),
        ),
      ],
    ),
    FormCard(
      icon: Icons.timer_outlined,
      title: 'Delivery time',
      detail: 'From the order to the door.',
      children: [
        FieldPair(
          Labeled(
            'Fastest',
            child: NumberField(
              controller: _etaMin,
              suffix: 'min',
              validator: _number,
            ),
          ),
          Labeled(
            'Slowest',
            child: NumberField(
              controller: _etaMax,
              suffix: 'min',
              validator: (v) {
                final fastest = int.tryParse(_etaMin.text.trim());
                final slowest = int.tryParse((v ?? '').trim());
                if (slowest != null && fastest != null && slowest < fastest) {
                  return 'Must be at least $fastest';
                }
                return _number(v);
              },
            ),
          ),
        ),
      ],
    ),
  ];

  /// The most an owner can enter, so that 160 instead of 16 is noticed.
  static const _maxTax = 30;

  List<Widget> _gst() => [
    FormCard(
      icon: Icons.receipt_long_outlined,
      title: 'GST on each order',
      detail:
          'Added to the price of the dishes, after any discount. Customers '
          'see it in their cart. Delivery is not taxed.',
      children: [
        Labeled(
          'GST',
          help: 'Enter 0 if you do not charge GST.',
          child: NumberField(
            controller: _tax,
            hint: '16',
            suffix: '%',
            validator: (v) {
              final percent = int.tryParse((v ?? '').trim());
              if (percent == null) return 'Enter your GST, or 0 for none';
              return percent > _maxTax ? 'Must be $_maxTax or less' : null;
            },
          ),
        ),
        ListenableBuilder(
          listenable: _tax,
          builder: (context, _) {
            final percent = int.tryParse(_tax.text.trim());
            if (percent == null || percent > _maxTax) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                'On dishes for ${money(1000)}, the customer pays '
                '${money(percent * 10)} GST.',
                style: AppText.detail,
              ),
            );
          },
        ),
      ],
    ),
  ];

  static const _usualHours = [
    ('11:00 AM', '11:00 PM'),
    ('12:00 PM', '12:00 AM'),
    ('5:00 PM', '2:00 AM'),
  ];

  List<Widget> _hours() => [
    FormCard(
      icon: Icons.schedule_rounded,
      title: 'Every day',
      detail: 'Customers see these times on your page.',
      children: [
        FieldPair(
          _TimeTile(
            label: 'Opens',
            icon: Icons.wb_sunny_outlined,
            controller: _opens,
            suggestedHour: 11,
            onChanged: () => setState(() {}),
          ),
          _TimeTile(
            label: 'Closes',
            icon: Icons.nightlight_outlined,
            controller: _closes,
            suggestedHour: 23,
            required: true,
            onChanged: () => setState(() {}),
          ),
        ),
        Text('Usual times', style: AppText.detail),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (opens, closes) in _usualHours)
              ChoicePill(
                label:
                    '${opens.replaceFirst(':00', '')} – '
                    '${closes.replaceFirst(':00', '')}',
                selected: _opens.text == opens && _closes.text == closes,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                onTap: () => setState(() {
                  _opens.text = opens;
                  _closes.text = closes;
                }),
              ),
          ],
        ),
        const SizedBox(height: 14),
      ],
    ),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        'These times do not stop orders. To stop them, choose Closed on the '
        'Home tab.',
        style: AppText.detail,
      ),
    ),
  ];

  List<Widget> _photo() => [
    FormCard(
      icon: Icons.photo_camera_outlined,
      title: 'Photo',
      detail: 'The first thing customers see. Your best dish works well.',
      children: [
        PhotoField(
          url: _image,
          onUploading: (value) => setState(() => _uploading = value),
        ),
      ],
    ),
    FormCard(
      icon: Icons.campaign_outlined,
      title: 'Headline offer',
      detail: 'Optional. A short line below your name.',
      children: [
        Labeled(
          'Offer',
          help: 'This is only text. For discounts, use Deals.',
          child: TextFormField(
            controller: _offer,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Free dessert above Rs 2,000',
            ),
          ),
        ),
      ],
    ),
  ];

  String? _number(String? value) =>
      int.tryParse((value ?? '').trim()) == null ? 'Enter a number' : null;
}

class _FieldError extends StatelessWidget {
  const _FieldError(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      text,
      style: AppText.detail.copyWith(color: AppColors.destructive),
    ),
  );
}

/// A time in large type. Tap it to change it.
class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.icon,
    required this.controller,
    required this.suggestedHour,
    required this.onChanged,
    this.required = false,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;
  final int suggestedHour;
  final bool required;
  final VoidCallback onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          parseTimeOfDay(controller.text) ??
          TimeOfDay(hour: suggestedHour, minute: 0),
    );
    if (picked == null || !context.mounted) return;
    controller.text = formatTimeOfDay(picked);
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final time = controller.text.trim();
    return FormField<String>(
      validator: (_) => required && controller.text.trim().isEmpty
          ? 'Pick a closing time'
          : null,
      builder: (field) {
        // A usual time below may have filled it in since.
        final error = time.isEmpty ? field.errorText : null;
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: AppColors.background,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: error == null
                        ? AppColors.border
                        : AppColors.destructive,
                  ),
                ),
                child: InkWell(
                  onTap: () => _pick(context),
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(icon, size: 22, color: AppColors.primary),
                            const SizedBox(height: 12),
                            Text(
                              required || time.isNotEmpty
                                  ? label
                                  : '$label (optional)',
                              style: AppText.detail,
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                time.isEmpty ? 'Pick a time' : time,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: time.isEmpty
                                          ? AppColors.mutedForeground
                                          : null,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!required && time.isNotEmpty)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: IconButton(
                            tooltip: 'Remove the time',
                            onPressed: () {
                              controller.clear();
                              onChanged();
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (error != null) _FieldError(error),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../controllers/offers_controller.dart';
import '../../controllers/restaurant_controller.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../data/models/offer_models.dart';
import '../../widgets/form_page.dart';
import '../../widgets/segment_tabs.dart';
import 'deal_ticket.dart';

class DealIdea {
  const DealIdea({
    required this.icon,
    required this.title,
    required this.description,
    this.kind,
    this.value = 0,
    this.maxDiscount,
    this.minSpend = 0,
  });

  final IconData icon;
  final String title;
  final String description;

  /// percent, fixed, or null for a deal without a code.
  final String? kind;
  final int value;
  final int? maxDiscount;
  final int minSpend;
}

class OfferFormView extends StatefulWidget {
  const OfferFormView({super.key, this.offer, this.idea});

  final OfferModel? offer; // null = creating a new deal

  /// Fills in a new deal. The owner still checks and publishes it.
  final DealIdea? idea;

  @override
  State<OfferFormView> createState() => _OfferFormViewState();
}

class _OfferFormViewState extends State<OfferFormView> {
  final _formKey = GlobalKey<FormState>();
  final OffersController _offers = Get.find<OffersController>();

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _expires = TextEditingController();
  final _code = TextEditingController();
  final _value = TextEditingController();
  final _maxDiscount = TextEditingController();
  final _minSpend = TextEditingController(text: '0');
  String _tone = 'primary';
  bool _useCode = false;
  String _kind = 'percent';
  DateTime? _expiresAt;
  final _maxUses = TextEditingController();
  final _maxUsesPerCustomer = TextEditingController();

  bool get _isEdit => widget.offer != null;

  @override
  void initState() {
    super.initState();
    final offer = widget.offer;
    final idea = widget.idea;
    if (idea != null) {
      _title.text = idea.title;
      _description.text = idea.description;
      if (idea.kind != null) {
        _useCode = true;
        _kind = idea.kind!;
        _value.text = '${idea.value}';
        _maxDiscount.text = '${idea.maxDiscount ?? ''}';
        _minSpend.text = '${idea.minSpend}';
        _code.text = _suggestedCode(idea.value);
      }
    }
    if (offer != null) {
      _title.text = offer.title;
      _description.text = offer.description;
      _expires.text = offer.expiresIn;
      _tone = offer.tone;
      final coupon = _offers.couponFor(offer.code);
      if (offer.code != null && coupon != null) {
        _useCode = true;
        _code.text = offer.code!;
        _kind = coupon.kind;
        _value.text = '${coupon.value}';
        _maxDiscount.text = coupon.maxDiscount == null
            ? ''
            : '${coupon.maxDiscount}';
        _minSpend.text = '${coupon.minSpend}';
        _expiresAt = coupon.expiresAt;
        _maxUses.text = coupon.maxUses == null ? '' : '${coupon.maxUses}';
        _maxUsesPerCustomer.text = coupon.maxUsesPerCustomer == null
            ? ''
            : '${coupon.maxUsesPerCustomer}';
      }
    }
  }

  /// Codes are shared by all restaurants, so this one starts with the name.
  String _suggestedCode(int value) {
    final name = (Get.find<RestaurantController>().restaurant.value?.name ?? '')
        .toUpperCase()
        .replaceAll(RegExp('[^A-Z0-9]'), '');
    return '${name.length > 8 ? name.substring(0, 8) : name}$value';
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _expires,
      _code,
      _value,
      _maxDiscount,
      _minSpend,
      _maxUses,
      _maxUsesPerCustomer,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!validateForm(_formKey)) return;
    FocusScope.of(context).unfocus();

    DiscountInput? discount;
    if (_useCode) {
      final maxText = _maxDiscount.text.trim();
      discount = DiscountInput(
        code: _code.text.trim().toUpperCase(),
        kind: _kind,
        value: int.parse(_value.text.trim()),
        maxDiscount: (_kind == 'percent' && maxText.isNotEmpty)
            ? int.parse(maxText)
            : null,
        minSpend: int.tryParse(_minSpend.text.trim()) ?? 0,
        expiresAt: _expiresAt,
        maxUses: _positive(_maxUses.text),
        maxUsesPerCustomer: _positive(_maxUsesPerCustomer.text),
      );
    }

    final ok = await _offers.saveOffer(
      existing: widget.offer,
      title: _title.text,
      description: _description.text,
      expiresIn: _expiresText(),
      tone: _tone,
      discount: discount,
    );
    if (!ok || !mounted) return;
    showSuccess(_isEdit ? 'Deal saved' : 'Your deal is live');
    Navigator.of(context).pop();
  }

  Future<void> _delete(OfferModel offer) async {
    final ok = await confirmDialog(
      'Delete this deal?',
      offer.code == null
          ? 'Customers will no longer see it.'
          : 'Its discount code ${offer.code} will stop working too.',
    );
    if (!ok) return;
    await _offers.deleteOffer(offer);
    final gone = !_offers.offers.any((other) => other.id == offer.id);
    if (gone && mounted) Navigator.of(context).pop();
  }

  String _formatDate(DateTime date) => DateFormat('d MMM yyyy').format(date);

  static int? _positive(String text) {
    final n = int.tryParse(text.trim());
    return (n != null && n > 0) ? n : null;
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final current = _expiresAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: (current != null && current.isAfter(now))
          ? current
          : now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked == null) return;
    // The code keeps working until the END of the chosen day.
    setState(
      () => _expiresAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        23,
        59,
        59,
      ),
    );
  }

  // If the owner picked an end date but left "How long" empty, fill it in for them.
  String _expiresText() {
    if (_expires.text.trim().isNotEmpty || !_useCode || _expiresAt == null)
      return _expires.text;
    return 'Ends ${_formatDate(_expiresAt!)}';
  }

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer;
    return Obx(
      () => FormPage(
        title: _isEdit ? 'Edit deal' : 'New deal',
        formKey: _formKey,
        onBack: () => Navigator.of(context).pop(),
        saveLabel: _isEdit ? 'Save changes' : 'Publish deal',
        saving: _offers.isSaving.value,
        onSave: _save,
        children: [
          _preview(),
          FormCard(
            icon: Icons.campaign_outlined,
            title: 'What customers read',
            children: [
              Labeled(
                'Title',
                child: TextFormField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: '20% off BBQ platters',
                  ),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Enter a title' : null,
                ),
              ),
              Labeled(
                'Details',
                optional: true,
                child: TextFormField(
                  controller: _description,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'What customers get, and on which dishes',
                  ),
                ),
              ),
              Labeled(
                'How long',
                optional: true,
                help: 'Customers see this text next to the deal.',
                child: TextFormField(
                  controller: _expires,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(hintText: 'Ends Sunday'),
                ),
              ),
            ],
          ),
          FormCard(
            icon: Icons.confirmation_number_outlined,
            title: 'Discount code',
            detail: 'Optional. Customers type it at checkout.',
            children: [
              SwitchRow(
                title: 'Use a code',
                detail: 'The discount is taken off by itself',
                value: _useCode,
                onChanged: (value) => setState(() => _useCode = value),
              ),
              if (_useCode) ..._codeFields(),
            ],
          ),
          if (_useCode)
            FormCard(
              icon: Icons.tune_rounded,
              title: 'Limits',
              detail: 'All optional.',
              children: _limitFields(),
            ),
          if (offer != null)
            DeleteButton(label: 'Delete deal', onPressed: () => _delete(offer)),
        ],
      ),
    );
  }

  /// The deal as it looks with what is filled in so far.
  Widget _preview() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Preview', style: AppText.detail),
        const SizedBox(height: 6),
        ListenableBuilder(
          listenable: Listenable.merge([
            _title, _description, _expires, _code, _value, //
            _maxDiscount, _minSpend,
          ]),
          builder: (context, _) {
            final title = _title.text.trim();
            final value = int.tryParse(_value.text.trim()) ?? 0;
            return DealTicket(
              offer: OfferModel.fromMap({
                'id': 'preview',
                'title': title.isEmpty ? 'Your deal' : title,
                'description': _description.text.trim(),
                'expires_in': _expiresText().trim(),
                'is_active': true,
              }),
              coupon: !_useCode || value == 0
                  ? null
                  : CouponModel.fromMap({
                      'code': _code.text.trim().isEmpty
                          ? 'CODE'
                          : _code.text.trim().toUpperCase(),
                      'kind': _kind,
                      'value': value,
                      'min_spend': int.tryParse(_minSpend.text.trim()) ?? 0,
                      'max_discount': _kind == 'percent'
                          ? _positive(_maxDiscount.text)
                          : null,
                    }),
            );
          },
        ),
      ],
    ),
  );

  List<Widget> _codeFields() {
    final percent = _kind == 'percent';
    return [
      const SizedBox(height: 12),
      Labeled(
        'Code',
        child: TextFormField(
          controller: _code,
          autocorrect: false,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'SAVE20'),
          validator: (v) {
            final code = (v ?? '').trim().toUpperCase();
            return RegExp(r'^[A-Z0-9]{3,20}$').hasMatch(code)
                ? null
                : 'Use 3 to 20 letters or numbers, no spaces';
          },
        ),
      ),
      Labeled(
        'Discount',
        child: Column(
          children: [
            SegmentTabs<String>(
              options: const {'percent': 'Percent', 'fixed': 'Rupees'},
              selected: _kind,
              onChanged: (value) => setState(() => _kind = value),
            ),
            const SizedBox(height: 10),
            NumberField(
              controller: _value,
              hint: percent ? '20' : '200',
              prefix: percent ? null : 'Rs',
              suffix: percent ? '% off' : 'off',
              validator: (v) {
                final value = int.tryParse((v ?? '').trim());
                if (value == null || value <= 0) return 'Enter a number';
                if (percent && value > 100) return 'At most 100';
                return null;
              },
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _limitFields() {
    final percent = _kind == 'percent';
    return [
      FieldPair(
        Labeled(
          'Minimum order',
          child: NumberField(controller: _minSpend, prefix: 'Rs'),
        ),
        percent
            ? Labeled(
                'Highest discount',
                child: NumberField(
                  controller: _maxDiscount,
                  prefix: 'Rs',
                  hint: 'No limit',
                ),
              )
            : const SizedBox.shrink(),
      ),
      FieldPair(
        Labeled(
          'Total uses',
          child: NumberField(controller: _maxUses, hint: 'No limit'),
        ),
        Labeled(
          'Uses per customer',
          child: NumberField(controller: _maxUsesPerCustomer, hint: 'No limit'),
        ),
      ),
      Labeled(
        'Last day',
        child: TextFormField(
          key: ValueKey(_expiresAt),
          readOnly: true,
          onTap: _pickExpiry,
          initialValue: _expiresAt == null ? '' : _formatDate(_expiresAt!),
          decoration: InputDecoration(
            hintText: 'No end date',
            suffixIcon: _expiresAt == null
                ? const Icon(Icons.event_outlined, size: 20)
                : IconButton(
                    tooltip: 'Remove the date',
                    onPressed: () => setState(() => _expiresAt = null),
                    icon: const Icon(Icons.close_rounded, size: 19),
                  ),
          ),
        ),
      ),
    ];
  }
}

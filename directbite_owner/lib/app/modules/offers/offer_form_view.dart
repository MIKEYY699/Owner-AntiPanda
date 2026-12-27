import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/offers_controller.dart';
import '../../core/app_theme.dart';
import '../../core/helpers.dart';
import '../../data/models/offer_models.dart';
import '../../widgets/common_widgets.dart';

class OfferFormView extends StatefulWidget {
  const OfferFormView({super.key, this.offer});

  final OfferModel? offer; // null = creating a new deal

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
        _maxDiscount.text = coupon.maxDiscount == null ? '' : '${coupon.maxDiscount}';
        _minSpend.text = '${coupon.minSpend}';
        _expiresAt = coupon.expiresAt;
        _maxUses.text = coupon.maxUses == null ? '' : '${coupon.maxUses}';
        _maxUsesPerCustomer.text = coupon.maxUsesPerCustomer == null ? '' : '${coupon.maxUsesPerCustomer}';
      }
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _expires, _code, _value, _maxDiscount, _minSpend, _maxUses, _maxUsesPerCustomer]) {
      c.dispose();
    }
    super.dispose();
  }

  void _clearForm() {
    _formKey.currentState?.reset();
    _title.clear();
    _description.clear();
    _expires.clear();
    _code.clear();
    _value.clear();
    _maxDiscount.clear();
    _minSpend.text = '0';
    _maxUses.clear();
    _maxUsesPerCustomer.clear();
    setState(() {
      _expiresAt = null;
      _tone = 'primary';
      _useCode = false;
      _kind = 'percent';
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    DiscountInput? discount;
    if (_useCode) {
      final maxText = _maxDiscount.text.trim();
      discount = DiscountInput(
        code: _code.text.trim().toUpperCase(),
        kind: _kind,
        value: int.parse(_value.text.trim()),
        maxDiscount: (_kind == 'percent' && maxText.isNotEmpty) ? int.parse(maxText) : null,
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
    if (_isEdit) {
      await showSavedDialog(
        title: 'Deal updated',
        message: '"${_title.text.trim()}" has been updated successfully.',
        buttonLabel: 'Done',
      );
      Get.back();
    } else {
      final savedName = _title.text.trim();
      _clearForm();
      await showSavedDialog(
        title: 'Deal published',
        message: '"$savedName" is now live for customers.',
        buttonLabel: 'Add another',
      );
    }
  }

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  String _formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  static int? _positive(String text) {
    final n = int.tryParse(text.trim());
    return (n != null && n > 0) ? n : null;
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final current = _expiresAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: (current != null && current.isAfter(now)) ? current : now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked == null) return;
    // The code keeps working until the END of the chosen day.
    setState(() => _expiresAt = DateTime(picked.year, picked.month, picked.day, 23, 59, 59));
  }

  // If the owner picked an end date but left "How long is it valid?" empty, fill it in for them.
  String _expiresText() {
    if (_expires.text.trim().isNotEmpty || !_useCode || _expiresAt == null) return _expires.text;
    return 'Ends ${_formatDate(_expiresAt!)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(title: _isEdit ? 'Edit deal' : 'New deal'),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: inputDeco('Deal title', hint: '20% off BBQ platters', icon: Icons.local_offer_outlined),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: inputDeco('Details (optional)', hint: 'Valid on dine-in and delivery'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _expires,
                decoration: inputDeco('How long is it valid?', hint: 'Ends Sunday', icon: Icons.timer_outlined),
              ),
              const SectionTitle('Colour'),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in const {'primary': 'Orange', 'accent': 'Green', 'warning': 'Gold'}.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: _tone == entry.key,
                      onSelected: (_) => setState(() => _tone = entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Add a discount code'),
                subtitle: const Text('Customers type the code at checkout'),
                value: _useCode,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _useCode = v),
              ),
              if (_useCode) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: inputDeco('Code', hint: 'SAVE20', icon: Icons.confirmation_number_outlined),
                  validator: (v) {
                    final code = (v ?? '').trim().toUpperCase();
                    if (!RegExp(r'^[A-Z0-9]{3,20}$').hasMatch(code)) {
                      return 'Use 3 to 20 letters or numbers, no spaces';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'percent', label: Text('Percent off')),
                      ButtonSegment(value: 'fixed', label: Text('Rs off')),
                    ],
                    selected: {_kind},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => setState(() => _kind = s.first),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _value,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: inputDeco(_kind == 'percent' ? 'Percent' : 'Amount',
                            prefixText: _kind == 'percent' ? null : 'Rs '),
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          if (n == null || n <= 0) return 'Enter a number';
                          if (_kind == 'percent' && n > 100) return 'Max 100';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _minSpend,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: inputDeco('Minimum order', prefixText: 'Rs '),
                      ),
                    ),
                  ],
                ),
                if (_kind == 'percent') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _maxDiscount,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: inputDeco('Maximum discount (optional)', prefixText: 'Rs '),
                  ),
                ],
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _pickExpiry,
                  child: InputDecorator(
                    decoration: inputDeco('Code valid until (optional)', icon: Icons.event_outlined),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _expiresAt == null ? 'No end date' : _formatDate(_expiresAt!),
                            style: TextStyle(color: _expiresAt == null ? AppColors.muted : AppColors.text),
                          ),
                        ),
                        if (_expiresAt != null)
                          InkWell(
                            onTap: () => setState(() => _expiresAt = null),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.close, size: 18),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _maxUses,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: inputDeco('Total uses (optional)', hint: 'Unlimited'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _maxUsesPerCustomer,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: inputDeco('Per customer (optional)', hint: 'Unlimited'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              Obx(() => PrimaryButton(
                    label: _isEdit ? 'Save changes' : 'Publish deal',
                    loading: _offers.isSaving.value,
                    onPressed: _save,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

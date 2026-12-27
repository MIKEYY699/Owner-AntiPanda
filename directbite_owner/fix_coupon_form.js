// Owner app: adds "Code valid until", "Total uses" and "Uses per customer" to the discount-code part
// of the deal form (the database already enforces them since step 5).
// Run from inside the owner app folder (the one that contains pubspec.yaml):   node fix_coupon_form.js
// Makes a .bak copy of every file it changes. Safe to run twice.

const fs = require('fs');
const path = require('path');

const base = path.join('lib', 'app');
if (!fs.existsSync(base)) {
  console.log('Wrong folder. Open the owner app folder (the one with pubspec.yaml) and run again.');
  process.exit(1);
}
let done = 0, skipped = 0, failed = 0;

function edit(rel, find, replace, label) {
  const file = path.join(base, ...rel.split('/'));
  if (!fs.existsSync(file)) { console.log('MISSING FILE: ' + rel); failed++; return; }
  const original = fs.readFileSync(file, 'utf8');
  const crlf = (original.match(/\r\n/g) || []).length > (original.match(/(?<!\r)\n/g) || []).length;
  let text = original.replace(/\r\n/g, '\n');
  if (text.includes(replace)) { skipped++; console.log('already done: ' + label); return; }
  const count = text.split(find).length - 1;
  if (count === 0) { failed++; console.log('NOT FOUND:    ' + label + '  (' + rel + ')'); return; }
  if (count > 1) { failed++; console.log('FOUND MORE THAN ONCE (skipped): ' + label); return; }
  if (!fs.existsSync(file + '.bak')) fs.copyFileSync(file, file + '.bak');
  text = text.replace(find, () => replace);
  fs.writeFileSync(file, crlf ? text.replace(/\n/g, '\r\n') : text, 'utf8');
  done++; console.log('changed:      ' + label);
}

// ---------------- models
const M = 'data/models/offer_models.dart';
edit(M, "    required this.description,\n    required this.active,\n  });",
        "    required this.description,\n    required this.active,\n    this.expiresAt,\n    this.maxUses,\n    this.maxUsesPerCustomer,\n  });", 'coupon model: constructor');
edit(M, "  final String description;\n  final bool active;\n\n  factory CouponModel.fromMap",
        "  final String description;\n  final bool active;\n  final DateTime? expiresAt;\n  final int? maxUses;\n  final int? maxUsesPerCustomer;\n\n  factory CouponModel.fromMap", 'coupon model: fields');
edit(M, "        active: (m['active'] as bool?) ?? true,\n      );",
        "        active: (m['active'] as bool?) ?? true,\n        expiresAt: m['expires_at'] == null ? null : DateTime.tryParse(m['expires_at'] as String)?.toLocal(),\n        maxUses: m['max_uses'] == null ? null : asInt(m['max_uses']),\n        maxUsesPerCustomer: m['max_uses_per_customer'] == null ? null : asInt(m['max_uses_per_customer']),\n      );", 'coupon model: read from database');
edit(M, "    required this.minSpend,\n  });\n\n  final String code;\n  final String kind;\n  final int value;\n  final int? maxDiscount;\n  final int minSpend;\n}",
        "    required this.minSpend,\n    this.expiresAt,\n    this.maxUses,\n    this.maxUsesPerCustomer,\n  });\n\n  final String code;\n  final String kind;\n  final int value;\n  final int? maxDiscount;\n  final int minSpend;\n  final DateTime? expiresAt;\n  final int? maxUses;\n  final int? maxUsesPerCustomer;\n}", 'discount input: new fields');

// ---------------- controller (saves to the database)
edit('controllers/offers_controller.dart',
  "          'min_spend': discount.minSpend,\n          'description': CouponModel.describe(",
  "          'min_spend': discount.minSpend,\n          'expires_at': discount.expiresAt?.toUtc().toIso8601String(),\n          'max_uses': discount.maxUses,\n          'max_uses_per_customer': discount.maxUsesPerCustomer,\n          'description': CouponModel.describe(", 'controller: save new fields');

// ---------------- form
const F = 'modules/offers/offer_form_view.dart';
edit(F, "  String _kind = 'percent';\n\n  bool get _isEdit",
        "  String _kind = 'percent';\n  DateTime? _expiresAt;\n  final _maxUses = TextEditingController();\n  final _maxUsesPerCustomer = TextEditingController();\n\n  bool get _isEdit", 'form: state');
edit(F, "        _minSpend.text = '${coupon.minSpend}';\n      }",
        "        _minSpend.text = '${coupon.minSpend}';\n        _expiresAt = coupon.expiresAt;\n        _maxUses.text = coupon.maxUses == null ? '' : '${coupon.maxUses}';\n        _maxUsesPerCustomer.text = coupon.maxUsesPerCustomer == null ? '' : '${coupon.maxUsesPerCustomer}';\n      }", 'form: load existing values');
edit(F, "[_title, _description, _expires, _code, _value, _maxDiscount, _minSpend]",
        "[_title, _description, _expires, _code, _value, _maxDiscount, _minSpend, _maxUses, _maxUsesPerCustomer]", 'form: dispose');
edit(F, "    _minSpend.text = '0';\n    setState(() {\n      _tone = 'primary';",
        "    _minSpend.text = '0';\n    _maxUses.clear();\n    _maxUsesPerCustomer.clear();\n    setState(() {\n      _expiresAt = null;\n      _tone = 'primary';", 'form: clear');
edit(F, "        minSpend: int.tryParse(_minSpend.text.trim()) ?? 0,\n      );",
        "        minSpend: int.tryParse(_minSpend.text.trim()) ?? 0,\n        expiresAt: _expiresAt,\n        maxUses: _positive(_maxUses.text),\n        maxUsesPerCustomer: _positive(_maxUsesPerCustomer.text),\n      );", 'form: send new values');
edit(F, "      expiresIn: _expires.text,\n", "      expiresIn: _expiresText(),\n", 'form: deal text from date');
edit(F, "  @override\n  Widget build(BuildContext context) {\n    return Scaffold(\n      appBar: buildAppBar(title: _isEdit",
`  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  String _formatDate(DateTime d) => '\${d.day} \${_months[d.month - 1]} \${d.year}';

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
    return 'Ends \${_formatDate(_expiresAt!)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(title: _isEdit`, 'form: helpers');
edit(F, "                    decoration: inputDeco('Maximum discount (optional)', prefixText: 'Rs '),\n                  ),\n                ],\n              ],\n              const SizedBox(height: 24),",
`                    decoration: inputDeco('Maximum discount (optional)', prefixText: 'Rs '),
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
              const SizedBox(height: 24),`, 'form: new boxes');

console.log(`\nDone. changed ${done}, already done ${skipped}, problems ${failed}.`);

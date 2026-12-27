// Owner app: tells the owner when the admin has NOT approved / has paused / has removed their restaurant,
// and updates by itself the moment the admin changes it (no need to log in again).
// Run from inside the owner app folder (the one that contains pubspec.yaml):   node fix_status_banner.js
// Makes a .bak copy of every file it changes. Safe to run twice.

const fs = require('fs');
const path = require('path');

const base = path.join('lib', 'app');
if (!fs.existsSync(base)) {
  console.log('Wrong folder. Open the owner app folder (the one with pubspec.yaml) and run again.');
  process.exit(1);
}
let done = 0, skipped = 0, failed = 0;

function load(rel) {
  const file = path.join(base, ...rel.split('/'));
  if (!fs.existsSync(file)) return null;
  const original = fs.readFileSync(file, 'utf8');
  const crlf = (original.match(/\r\n/g) || []).length > (original.match(/(?<!\r)\n/g) || []).length;
  return { file, crlf, text: original.replace(/\r\n/g, '\n') };
}
function save(f, text) {
  if (!fs.existsSync(f.file + '.bak')) fs.copyFileSync(f.file, f.file + '.bak');
  fs.writeFileSync(f.file, f.crlf ? text.replace(/\n/g, '\r\n') : text, 'utf8');
}
function edit(rel, find, replace, label) {
  const f = load(rel);
  if (!f) { console.log('MISSING FILE: ' + rel); failed++; return; }
  if (f.text.includes(replace)) { skipped++; console.log('already done: ' + label); return; }
  const count = f.text.split(find).length - 1;
  if (count === 0) { failed++; console.log('NOT FOUND:    ' + label + '  (' + rel + ')'); return; }
  if (count > 1) { failed++; console.log('FOUND MORE THAN ONCE (skipped): ' + label); return; }
  save(f, f.text.replace(find, () => replace));
  done++; console.log('changed:      ' + label);
}
function append(rel, text, marker, label) {
  const f = load(rel);
  if (!f) { console.log('MISSING FILE: ' + rel); failed++; return; }
  if (f.text.includes(marker)) { skipped++; console.log('already done: ' + label); return; }
  save(f, f.text.replace(/\s*$/, '\n') + text);
  done++; console.log('changed:      ' + label);
}

// ---- 1. The model knows the admin's decision
const M = 'data/models/restaurant_model.dart';
edit(M, "    required this.closesAt,\n    this.opensAt,\n  });",
        "    required this.closesAt,\n    this.opensAt,\n    this.platformStatus = 'active',\n    this.statusReason,\n  });", 'model: constructor');
edit(M, "  final String? opensAt;\n\n  factory RestaurantModel.fromMap",
        "  final String? opensAt;\n  final String platformStatus; // pending | active | paused | cancelled (set by the admin)\n  final String? statusReason;\n\n  factory RestaurantModel.fromMap", 'model: fields');
edit(M, "        opensAt: m['opens_at'] as String?,\n      );",
        "        opensAt: m['opens_at'] as String?,\n        platformStatus: (m['platform_status'] as String?) ?? 'active',\n        statusReason: m['status_reason'] as String?,\n      );", 'model: read from database');

// ---- 2. Live updates when the admin changes the restaurant
const C = 'controllers/restaurant_controller.dart';
edit(C, "  final isSaving = false.obs;\n", "  final isSaving = false.obs;\n  RealtimeChannel? _channel;\n", 'controller: channel field');
edit(C, "    restaurant.value = await _repo.fetchMine(uid);\n    return restaurant.value;\n  }\n\n  void clear() => restaurant.value = null;\n",
`    restaurant.value = await _repo.fetchMine(uid);
    _listen();
    return restaurant.value;
  }

  void clear() {
    _stopListening();
    restaurant.value = null;
  }

  // When the admin approves, pauses or edits this restaurant, update the app at once.
  void _listen() {
    _stopListening();
    final restaurantId = restaurant.value?.id;
    if (restaurantId == null) return;
    _channel = Supabase.instance.client
        .channel('my-restaurant-\$restaurantId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'restaurants',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: restaurantId,
          ),
          callback: (payload) {
            try {
              restaurant.value = RestaurantModel.fromMap(
                Map<String, dynamic>.from(payload.newRecord),
              );
            } catch (_) {
              // Ignore a malformed update; the next refresh will fix it.
            }
          },
        )
        .subscribe();
  }

  void _stopListening() {
    final channel = _channel;
    if (channel != null) Supabase.instance.client.removeChannel(channel);
    _channel = null;
  }
`, 'controller: live updates');

// ---- 3. The banner on the dashboard
const D = 'modules/dashboard/dashboard_view.dart';
edit(D, "        onRefresh: () async {\n          await orders.load(silent: true);",
        "        onRefresh: () async {\n          await rc.loadMine();\n          await orders.load(silent: true);", 'dashboard: refresh also reloads restaurant');
edit(D, "                children: [\n                  AppCard(\n                    child: Column(\n                      crossAxisAlignment: CrossAxisAlignment.start,\n                      children: [\n                        const Row(\n                          children: [\n                            Icon(Icons.storefront_rounded",
        "                children: [\n                  _PlatformBanner(rc: rc),\n                  AppCard(\n                    child: Column(\n                      crossAxisAlignment: CrossAxisAlignment.start,\n                      children: [\n                        const Row(\n                          children: [\n                            Icon(Icons.storefront_rounded", 'dashboard: banner placed');
append(D,
`/// Shown only when the admin has not approved, or has paused/removed, this restaurant.
class _PlatformBanner extends StatelessWidget {
  const _PlatformBanner({required this.rc});

  final RestaurantController rc;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final restaurant = rc.restaurant.value;
      if (restaurant == null || restaurant.platformStatus == 'active') {
        return const SizedBox.shrink();
      }

      var title = 'Restaurant not live';
      var message = "Customers can't see your restaurant or order from it right now.";
      var icon = Icons.info_outline_rounded;
      var color = AppColors.danger;
      var soft = AppColors.dangerSoft;

      if (restaurant.platformStatus == 'pending') {
        title = 'Waiting for approval';
        message =
            "DirectBite is reviewing your restaurant. Customers can't see it or order from it yet. This screen updates by itself when it is approved.";
        icon = Icons.hourglass_top_rounded;
        color = AppColors.warning;
        soft = AppColors.warningSoft;
      } else if (restaurant.platformStatus == 'paused') {
        title = 'Restaurant paused';
        message =
            "DirectBite has paused your restaurant. Customers can't see it or place orders until it is switched back on.";
      } else if (restaurant.platformStatus == 'cancelled') {
        title = 'Restaurant removed';
        message = "DirectBite has removed your restaurant from the app. Customers can't see it.";
      }

      final reason = restaurant.statusReason?.trim() ?? '';
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      message,
                      style: const TextStyle(color: AppColors.text, fontSize: 13),
                    ),
                    if (reason.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Note from DirectBite: $reason',
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
`, 'class _PlatformBanner', 'dashboard: banner widget');

console.log(`\nDone. changed ${done}, already done ${skipped}, problems ${failed}.`);

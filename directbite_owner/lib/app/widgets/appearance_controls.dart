import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/app_text.dart';
import '../services/appearance_service.dart';
import 'app_card.dart';
import 'icon_action_button.dart';
import 'icon_tile.dart';
import 'segment_tabs.dart';

/// Switches between light and dark with one tap.
class AppearanceButton extends StatelessWidget {
  const AppearanceButton({super.key});

  @override
  Widget build(BuildContext context) {
    final appearance = Get.find<AppearanceService>();
    return Obx(() {
      final dark = appearance.isDark.value;
      return IconActionButton(
        icon: dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        tooltip: dark ? 'Turn dark mode off' : 'Turn dark mode on',
        onTap: () =>
            appearance.setMode(dark ? ThemeMode.light : ThemeMode.dark),
      );
    });
  }
}

class AppearanceCard extends StatelessWidget {
  const AppearanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    final appearance = Get.find<AppearanceService>();
    return AppCard(
      radius: 16,
      child: Column(
        children: [
          Row(
            children: [
              const IconTile(Icons.dark_mode_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dark mode', style: AppText.name),
                    Text('Easier on the eyes at night', style: AppText.detail),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Obx(
            () => SegmentTabs<ThemeMode>(
              options: const {
                ThemeMode.light: 'Off',
                ThemeMode.dark: 'On',
                ThemeMode.system: 'Same as phone',
              },
              selected: appearance.mode.value,
              onChanged: appearance.setMode,
            ),
          ),
        ],
      ),
    );
  }
}

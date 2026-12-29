import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import 'top_bar.dart';

/// One of the five main pages: a title that stays, and the content below it.
class TabPage extends StatelessWidget {
  const TabPage({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.leading,
  });

  final String title;
  final List<Widget> actions;
  final Widget? leading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                AppTopBar(title: title, actions: actions, leading: leading),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pull to refresh, with room below the last line for the floating tab bar.
class RefreshList extends StatelessWidget {
  const RefreshList({
    super.key,
    required this.onRefresh,
    required this.itemCount,
    required this.itemBuilder,
    this.top = 8,
  });

  final RefreshCallback onRefresh;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double top;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.card,
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(
          top: top,
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        itemCount: itemCount,
        itemBuilder: itemBuilder,
      ),
    );
  }
}

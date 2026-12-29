import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/app_card.dart';
import '../../core/app_colors.dart';

/// The orange top of the pages before signing in.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        width: double.infinity,
        // The card below covers the last part.
        padding: EdgeInsets.fromLTRB(
          24,
          MediaQuery.paddingOf(context).top + 36,
          24,
          72,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryFill, AppColors.primaryPressed],
          ),
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(32),
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/logo.png',
                        width: 52,
                        height: 52,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'DirectBite Owner',
                        style: text.titleLarge?.copyWith(color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  title,
                  style: text.displaySmall?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  detail,
                  style: text.bodyMedium?.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The form, lying half on the orange header.
class AuthCard extends StatelessWidget {
  const AuthCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Transform.translate(
      offset: const Offset(0, -44),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 492),
          child: AppCard(
            radius: 22,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Theme(
              data: theme.copyWith(
                inputDecorationTheme: theme.inputDecorationTheme.copyWith(
                  fillColor: AppColors.background,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

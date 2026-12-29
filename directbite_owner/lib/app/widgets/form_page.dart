import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/app_text.dart';
import 'app_card.dart';
import 'icon_tile.dart';
import 'top_bar.dart';
import 'motion.dart';

/// A page with fields and one main button that always stays in reach.
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
    required this.saveLabel,
    required this.onSave,
    this.saving = false,
    this.onBack,
    this.actions = const [],
    this.header,
    this.secondary,
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final String saveLabel;
  final VoidCallback onSave;
  final bool saving;
  final VoidCallback? onBack;
  final List<Widget> actions;

  /// Stays below the title while the fields scroll.
  final Widget? header;

  /// Below the main button.
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                AppTopBar(title: title, onBack: onBack, actions: actions),
                ?header,
                Expanded(
                  // Not a ListView: that forgets fields scrolled out of view,
                  // and then does not check them on saving.
                  child: SingleChildScrollView(
                    key: ValueKey(formKey),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: revealAll(children),
                      ),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PrimaryButton(
                          label: saveLabel,
                          loading: saving,
                          onPressed: onSave,
                        ),
                        ?secondary,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Checks every field, and scrolls to the first one that needs attention.
bool validateForm(GlobalKey<FormState> key) {
  final wrong = key.currentState!.validateGranularly();
  if (wrong.isEmpty) return true;
  Scrollable.ensureVisible(
    wrong.first.context,
    alignment: 0.2,
    duration: const Duration(milliseconds: 250),
  );
  return false;
}

/// Main button that shows a spinner while it works.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      child: FadeSwap(
        child: loading
            ? const SizedBox.square(
                key: ValueKey('loading'),
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              )
            : Text(label),
      ),
    );
  }
}

/// Fields that belong together, on a card of their own.
class FormCard extends StatelessWidget {
  const FormCard({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.detail,
  });

  final String title;
  final IconData icon;
  final String? detail;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        radius: 18,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        // The fields stand out from the card they are on.
        child: Theme(
          data: theme.copyWith(
            inputDecorationTheme: theme.inputDecorationTheme.copyWith(
              fillColor: AppColors.background,
            ),
          ),
          // Grows and shrinks with its fields.
          child: AnimatedSize(
            duration: Motion.of(context),
            curve: Motion.curve,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconTile(icon),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                          if (detail != null)
                            Text(detail!, style: AppText.detail),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The name of a field above the field itself, so it never disappears.
class Labeled extends StatelessWidget {
  const Labeled(
    this.label, {
    super.key,
    required this.child,
    this.optional = false,
    this.help,
  });

  final String label;
  final Widget child;
  final bool optional;
  final String? help;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              children: [
                if (optional)
                  TextSpan(
                    text: '  optional',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedForeground,
                    ),
                  ),
              ],
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 6),
          child,
          if (help != null) ...[
            const SizedBox(height: 5),
            Text(help!, style: AppText.detail),
          ],
        ],
      ),
    );
  }
}

/// Two fields next to each other, or below each other with large text.
class FieldPair extends StatelessWidget {
  const FieldPair(this.first, this.second, {super.key});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(10) > 13) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, second],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 12),
        Expanded(child: second),
      ],
    );
  }
}

class NumberField extends StatelessWidget {
  const NumberField({
    super.key,
    required this.controller,
    this.hint,
    this.prefix,
    this.suffix,
    this.validator,
  });

  final TextEditingController controller;
  final String? hint;
  final String? prefix;
  final String? suffix;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        hintText: hint,
        errorMaxLines: 2,
        // Always visible, unlike prefixText.
        prefixIcon: prefix == null ? null : _Unit(prefix!, left: 16, right: 6),
        prefixIconConstraints: const BoxConstraints(),
        suffixIcon: suffix == null ? null : _Unit(suffix!, left: 6, right: 16),
        suffixIconConstraints: const BoxConstraints(),
      ),
      validator: validator,
    );
  }
}

class _Unit extends StatelessWidget {
  const _Unit(this.text, {required this.left, required this.right});

  final String text;
  final double left;
  final double right;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: left, right: right),
    child: Text(
      text,
      style: TextStyle(fontSize: 14, color: AppColors.mutedForeground),
    ),
  );
}

/// A setting that is either on or off.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.name),
                    Text(detail, style: AppText.detail),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

/// The last thing on an edit page.
class DeleteButton extends StatelessWidget {
  const DeleteButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: TextButton(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.destructive,
        minimumSize: const Size(0, 48),
      ),
      onPressed: onPressed,
      child: Text(label),
    ),
  );
}

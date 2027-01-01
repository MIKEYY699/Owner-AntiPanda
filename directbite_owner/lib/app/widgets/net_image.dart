import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/photo_size.dart';
import 'motion.dart';

/// Picture from the internet, with a calm stand-in while it loads or fails.
class NetImage extends StatelessWidget {
  const NetImage({
    super.key,
    required this.url,
    this.width = 56,
    this.height = 56,
    this.radius = 12,
    this.icon = Icons.restaurant_rounded,
  });

  final String url;
  final double width;
  final double height;
  final double radius;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final pixels = PhotoSize.widthFor(context, width: width, height: height);
    final standIn = Container(
      color: AppColors.secondary,
      alignment: Alignment.center,
      child: Icon(icon, size: 24, color: AppColors.mutedForeground),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: url.isEmpty
            ? standIn
            : Image.network(
                PhotoSize.url(url, pixels),
                cacheWidth: pixels,
                fit: BoxFit.cover,
                frameBuilder: (context, child, frame, atOnce) => atOnce
                    ? child
                    : AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: Motion.of(context),
                        child: child,
                      ),
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : const PulseBox(),
                errorBuilder: (_, _, _) => standIn,
              ),
      ),
    );
  }
}

/// Softly changing block, shown while something loads.
class PulseBox extends StatefulWidget {
  const PulseBox({super.key, this.height, this.radius = 0});

  final double? height;
  final double radius;

  @override
  State<PulseBox> createState() => _PulseBoxState();
}

class _PulseBoxState extends State<PulseBox>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) => Container(
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          color: Color.lerp(
            AppColors.muted,
            AppColors.secondary,
            _controller.value,
          ),
        ),
      ),
    );
  }
}

/// A list that is still loading.
class LoadingList extends StatelessWidget {
  const LoadingList({super.key, this.rowHeight = 64, this.rows = 5});

  final double rowHeight;
  final int rows;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: rows,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => PulseBox(height: rowHeight, radius: 14),
      ),
    );
  }
}

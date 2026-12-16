import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

/// Sweeps a soft highlight across every [SkeletonBox] below it. One controller
/// drives the whole group so all the placeholders shimmer in step.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = ThemeConfig(context).isDarkMode;
    const highlight = Colors.white;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(-1.5 + 3 * t, -0.3),
            end: Alignment(-0.5 + 3 * t, 0.3),
            colors: [
              highlight.withOpacity(0.0),
              highlight.withOpacity(dark ? 0.10 : 0.55),
              highlight.withOpacity(0.0),
            ],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}

/// A rounded placeholder bar or block.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = ThemeConfig(context).isDarkMode;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2A2A2A) : const Color(0xFFE9EDF2),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Placeholder shaped like a card on the Jobs list, same size, spacing and
/// border, so the real cards replace it without the page jumping.
class JobCardSkeleton extends StatelessWidget {
  const JobCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBox(width: 120, height: 16),
              SkeletonBox(width: 76, height: 24, radius: 12),
            ],
          ),
          SizedBox(height: 10),
          SkeletonBox(width: 180, height: 12),
          SizedBox(height: 14),
          Row(
            children: [
              SkeletonBox(width: 96, height: 12),
              SizedBox(width: 16),
              SkeletonBox(width: 72, height: 12),
            ],
          ),
          SizedBox(height: 16),
          SkeletonBox(height: 44, radius: 12),
        ],
      ),
    );
  }
}

/// The Jobs list while it loads. Not scrollable: it is only ever on screen
/// for a moment and the real list takes over in the same place.
class JobListSkeleton extends StatelessWidget {
  const JobListSkeleton({super.key, this.count = 5});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ClipRect(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.only(
              left: 20,
              right: 20,
              top: 10,
              bottom: 100,
            ),
            child: Shimmer(
              child: Column(
                children: [for (var i = 0; i < count; i++) const JobCardSkeleton()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

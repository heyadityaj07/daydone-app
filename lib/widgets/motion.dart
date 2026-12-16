import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

/// Fades and slides a section up once, staggered by its position.
class Reveal extends StatelessWidget {
  const Reveal({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Cap the stagger so long job lists do not wait to appear.
    final delay = Duration(milliseconds: (index.clamp(0, 9)) * 45);
    return DelayedReveal(delay: delay, child: child);
  }
}

class DelayedReveal extends StatefulWidget {
  const DelayedReveal({required this.delay, required this.child});

  final Duration delay;
  final Widget child;

  @override
  State<DelayedReveal> createState() => DelayedRevealState();
}

class DelayedRevealState extends State<DelayedReveal>
    with SingleTickerProviderStateMixin {
  static const _animation = Duration(milliseconds: 420);

  // The stagger delay lives inside the animation itself (an Interval), so no
  // timer is needed and nothing is left pending if the screen closes early.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _animation + widget.delay,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay.inMilliseconds /
          (_animation + widget.delay).inMilliseconds,
      1.0,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - _curve.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Gives a tappable card a quick press-in feel. With [shell] it also draws the
/// round tonal button used for the notification bell.
class Pressable extends StatefulWidget {
  const Pressable({required this.onTap, required this.child, this.shell});

  final VoidCallback onTap;
  final Widget child;
  final ThemeConfig? shell;

  @override
  State<Pressable> createState() => PressableState();
}

class PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    Widget content = widget.child;
    final theme = widget.shell;
    if (theme != null) {
      content = Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.McardBackground,
          shape: BoxShape.circle,
          border: Border.all(color: theme.MstrokeColor),
        ),
        child: content,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: content,
      ),
    );
  }
}

/// Wraps list item [index] in a [Reveal] only for the first few items that are
/// on screen when the list opens. Items further down are built plainly so
/// scrolling stays quiet and cheap.
Widget revealListItem(int index, Widget child, {int max = 8}) =>
    index < max ? Reveal(index: index, child: child) : child;

/// A centred empty state: icon over a short message.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.MsecondaryText.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.MsecondaryText, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wraps each child of a column or list in a staggered [Reveal]. An
/// [Expanded] or [Flexible] keeps its flex and has its own child revealed, so
/// the layout is unchanged. The last [keepTail] children are left as they are.
List<Widget> revealAll(List<Widget> children, {int keepTail = 0}) {
  final count = children.length - keepTail;
  return [
    for (var i = 0; i < children.length; i++)
      if (i >= count)
        children[i]
      else if (children[i] is Expanded)
        Expanded(
          flex: (children[i] as Expanded).flex,
          child: Reveal(index: i, child: (children[i] as Expanded).child),
        )
      else if (children[i] is Flexible)
        Flexible(
          flex: (children[i] as Flexible).flex,
          fit: (children[i] as Flexible).fit,
          child: Reveal(index: i, child: (children[i] as Flexible).child),
        )
      else
        Reveal(index: i, child: children[i]),
  ];
}

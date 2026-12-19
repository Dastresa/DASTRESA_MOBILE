import 'package:material_ui/material_ui.dart';

/// Material 3 window size class breakpoints (logical pixels).
///
/// Compact: `< 600` (phone portrait)
/// Medium: `600 – 839` (tablet portrait / foldable)
/// Expanded: `>= 840` (tablet landscape / desktop)
const double kCompactBreakpoint = 600;
const double kExpandedBreakpoint = 840;

/// Maximum width for primary page content so lists, forms and text blocks
/// stay readable on tablets, foldables and desktop-sized windows.
const double kContentMaxWidth = 860;

/// Maximum width for reading prose and sheets so lines do not stretch across
/// very wide windows.
const double kReadingMaxWidth = 820;

/// Centers [child] and caps its width on large windows without affecting
/// compact layouts.
class AdaptiveContent extends StatelessWidget {
  const AdaptiveContent({
    super.key,
    required this.child,
    this.maxWidth = kContentMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

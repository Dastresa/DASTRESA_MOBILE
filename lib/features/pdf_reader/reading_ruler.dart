import 'package:material_ui/material_ui.dart';

/// A movable translucent focus band with dimmed surroundings.
class ReadingRulerOverlay extends StatelessWidget {
  const ReadingRulerOverlay({
    super.key,
    required this.fraction,
    required this.onChanged,
    this.heightFraction = 0.12,
    this.color = Colors.black,
  });

  /// 0..1 position of the band within the available height.
  final double fraction;
  final ValueChanged<double> onChanged;
  final double heightFraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;
          final bandHeight =
              (height * heightFraction).clamp(56.0, height * 0.4);
          final travel = (height - bandHeight).clamp(1.0, height);
          final top = (fraction.clamp(0.0, 1.0)) * travel;

          return Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: top,
                child: IgnorePointer(
                  child: ColoredBox(
                    color: color.withValues(alpha: 0.58),
                  ),
                ),
              ),
              Positioned(
                top: top + bandHeight,
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: ColoredBox(
                    color: color.withValues(alpha: 0.58),
                  ),
                ),
              ),
              Positioned(
                top: top,
                left: 0,
                right: 0,
                height: bandHeight,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (details) {
                    final next = (top + details.delta.dy) / travel;
                    onChanged(next.clamp(0.0, 1.0));
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.symmetric(
                        horizontal: BorderSide(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withValues(alpha: 0.9),
                          width: 2,
                        ),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 64,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

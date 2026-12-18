import 'package:material_ui/material_ui.dart';

/// Official Dastresa brand mark loaded from bundled assets.
class DastresaLogo extends StatelessWidget {
  const DastresaLogo({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.7),
          width: 1.6,
        ),
      ),
      child: Image.asset(
        'assets/images/logo.png',
        fit: BoxFit.contain,
        semanticLabel: 'Dastresa',
      ),
    );
  }
}

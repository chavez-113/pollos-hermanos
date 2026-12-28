import 'package:flutter/widgets.dart';

/// Igual que Icon (parche para Flutter 3.50: sin la capa secundaria de los duotone).
class PhosphorIcon extends StatelessWidget {
  const PhosphorIcon(this.icon, {super.key, this.size, this.color, this.semanticLabel});
  final IconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: size, color: color, semanticLabel: semanticLabel);
}

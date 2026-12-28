import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/string.dart';

class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.size = 36, this.emphasized = false});

  final String? name;
  final double size;

  /// Fondo oscuro, para destacarlo en la barra superior.
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (background, foreground) = emphasized ? (c.deep, c.onDeep) : (c.primaryFixed, c.onPrimaryFixed);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: name == null
          ? Icon(Icons.person_outline_rounded, color: foreground, size: size * 0.55)
          : Text(getInitials(name!), style: AppFonts.label(fontSize: size * 0.36, fontWeight: FontWeight.w700, color: foreground)),
    );
  }
}

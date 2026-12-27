import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Foto de una sede, con un icono si no hay o no carga.
class SiteImage extends StatelessWidget {
  const SiteImage({super.key, required this.url, this.size, this.height, this.radius = 12, this.expand = false});

  final String url;
  final double? size;
  final double? height;
  final double radius;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fallback = ColoredBox(
      color: c.surfaceContainer,
      child: Center(child: Icon(Icons.storefront_outlined, size: expand ? 40 : 22, color: c.outline)),
    );

    final width = expand ? double.infinity : size;
    final resolvedHeight = expand ? (height ?? 168) : size;
    final image = url.trim().isEmpty
        ? fallback
        : Image.network(
            url,
            width: width,
            height: resolvedHeight,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => fallback,
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: width, height: resolvedHeight, child: image),
    );
  }
}

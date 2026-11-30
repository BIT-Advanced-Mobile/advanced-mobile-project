import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/dish.dart';

class DishPhoto extends StatelessWidget {
  const DishPhoto({
    required this.dish,
    required this.height,
    this.width,
    this.borderRadius = 16,
    this.fit = BoxFit.cover,
    super.key,
  });

  final Dish dish;
  final double height;
  final double? width;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(borderRadius),
    child: SizedBox(
      height: height,
      width: width,
      child: dish.imageUrl == null
          ? _localPhoto()
          : Image.network(
              dish.imageUrl!,
              fit: fit,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : _localPhoto(),
              errorBuilder: (context, error, stackTrace) => _localPhoto(),
            ),
    ),
  );

  Widget _localPhoto() => Image.asset(
    dish.imageAsset,
    fit: fit,
    errorBuilder: (context, error, stackTrace) => Container(
      color: AppTheme.lightGreen,
      alignment: Alignment.center,
      child: const Icon(
        Icons.broken_image_outlined,
        color: AppTheme.green,
        size: 32,
      ),
    ),
  );
}

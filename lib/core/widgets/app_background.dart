import 'package:flutter/material.dart';
import '../constants/colors.dart';

class AppBackground extends StatelessWidget {
  final Widget child;
  final bool useSafeArea;

  const AppBackground({super.key, required this.child, this.useSafeArea = false});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.background,
                AppColors.fieldLight,
                AppColors.fieldAccent,
              ],
            ),
          ),
        ),
        Positioned(
          top: -80,
          right: -40,
          child: _GlowBlob(
            size: 220,
            color: AppColors.secondary.withOpacity(0.25),
          ),
        ),
        Positioned(
          bottom: -120,
          left: -60,
          child: _GlowBlob(
            size: 260,
            color: AppColors.primary.withOpacity(0.18),
          ),
        ),
        if (useSafeArea) SafeArea(child: child) else child,
      ],
    );
  }
}

class _GlowBlob extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowBlob({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

import 'package:flutter/material.dart';

/// Marca de CR Supps usada en login y pantallas principales.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.height = 48, this.borderRadius = 10});

  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        'assets/images/cr_supps_logo.png',
        height: height,
        fit: BoxFit.contain,
        semanticLabel: 'CR Supps',
      ),
    );
  }
}

/// Logo acompañado del título de la pantalla, para app bars.
class AppLogoTitle extends StatelessWidget {
  const AppLogoTitle(this.title, {super.key, this.height = 38});

  final String title;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLogo(height: height, borderRadius: 6),
        const SizedBox(width: 10),
        Text(title),
      ],
    );
  }
}

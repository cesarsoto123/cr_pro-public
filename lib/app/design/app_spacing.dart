import 'package:flutter/material.dart';

/// Spacing scale (base 4) used by the CRpro design system.
abstract final class AppSpacing {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

/// Corner radii for controls, cards, sheets and pills.
abstract final class AppRadii {
  static const double control = 12;
  static const double card = 16;
  static const double sheet = 24;
  static const double pill = 999;
}

/// The only shadows allowed by the design: floating nav/sheets and the record
/// glow. Data cards stay flat.
abstract final class AppElevation {
  static const List<BoxShadow> navShadow = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.45),
      offset: Offset(0, 12),
      blurRadius: 32,
    ),
  ];

  static const List<BoxShadow> recordGlow = [
    BoxShadow(color: Color.fromRGBO(255, 201, 107, 0.25), blurRadius: 24),
  ];
}

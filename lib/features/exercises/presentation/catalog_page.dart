import 'package:flutter/material.dart';

import '../../routines/presentation/routines_page.dart';

/// Legacy entry point for `/exercises`; opens the Rutinas hub on Catálogo.
class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoutinesPage(initialSegment: 1);
  }
}

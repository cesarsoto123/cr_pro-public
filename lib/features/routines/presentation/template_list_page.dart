import 'package:flutter/material.dart';

import 'routines_page.dart';

/// Legacy entry point for `/templates`; the hub owns the shell and segments.
class TemplateListPage extends StatelessWidget {
  const TemplateListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoutinesPage();
  }
}

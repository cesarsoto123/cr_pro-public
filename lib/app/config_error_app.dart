import 'package:flutter/material.dart';

import 'theme.dart';

class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CRpro',
      theme: AppTheme.light,
      home: Scaffold(
        appBar: AppBar(title: const Text('Configuración pendiente')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Faltan SUPABASE_URL y/o SUPABASE_ANON_KEY.',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              const Text(
                'Crea env/dev.json a partir de docs/specs/env/dev.example.json '
                'y ejecuta la app con:',
              ),
              const SizedBox(height: 8),
              const SelectableText(
                'flutter run --flavor dev --dart-define-from-file=env/dev.json',
              ),
              if (message != null) ...[
                const SizedBox(height: 24),
                const Text(
                  'Detalle:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                SelectableText(message!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

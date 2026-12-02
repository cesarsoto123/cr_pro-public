import 'dart:io';

/// Verifica la cobertura de la capa de dominio a partir de coverage/lcov.info.
///
/// Uso:
///   dart run tool/check_domain_coverage.dart --min 80
void main(List<String> args) {
  var minimum = 80.0;
  for (var index = 0; index < args.length - 1; index++) {
    if (args[index] == '--min') {
      minimum = double.tryParse(args[index + 1]) ?? minimum;
    }
  }

  final coverage = File('coverage/lcov.info');
  if (!coverage.existsSync()) {
    stderr.writeln(
      'No existe coverage/lcov.info. Ejecuta flutter test --coverage.',
    );
    exit(2);
  }

  final domainPattern = RegExp(r'lib[\\/]features[\\/][^\\/]+[\\/]domain[\\/]');
  var linesFound = 0;
  var linesHit = 0;
  String? source;

  for (final line in coverage.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      source = line.substring(3);
      continue;
    }
    if (source == null || !domainPattern.hasMatch(source)) {
      continue;
    }
    if (line.startsWith('LF:')) {
      linesFound += int.tryParse(line.substring(3)) ?? 0;
    } else if (line.startsWith('LH:')) {
      linesHit += int.tryParse(line.substring(3)) ?? 0;
    }
  }

  if (linesFound == 0) {
    stderr.writeln('No se encontraron archivos de dominio en lcov.info.');
    exit(2);
  }

  final percent = (linesHit / linesFound) * 100;
  stdout.writeln(
    'Cobertura de dominio: ${percent.toStringAsFixed(1)} % '
    '($linesHit/$linesFound líneas)',
  );

  if (percent < minimum) {
    stderr.writeln(
      'Cobertura por debajo del mínimo: ${minimum.toStringAsFixed(1)} %.',
    );
    exit(1);
  }
}

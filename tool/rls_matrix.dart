// Verificación de aislamiento RLS con dos usuarios reales.
//
// Uso:
//   dart run tool/rls_matrix.dart [env/dev.json]
//
// Crea dos cuentas de prueba, ejecuta la matriz A/B y deja los correos
// creados para que puedan borrarse desde Authentication > Users.
// No imprime contraseñas ni tokens.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

final _random = Random.secure();

Future<void> main(List<String> args) async {
  final envPath = args.isNotEmpty ? args.first : 'env/dev.json';
  final envFile = File(envPath);
  if (!envFile.existsSync()) {
    stderr.writeln('No existe $envPath');
    exit(2);
  }

  final config =
      jsonDecode(await envFile.readAsString()) as Map<String, dynamic>;
  final baseUrl = (config['SUPABASE_URL'] as String).replaceFirst(
    RegExp(r'/$'),
    '',
  );
  final anonKey = config['SUPABASE_ANON_KEY'] as String;

  final api = _Api(baseUrl: baseUrl, anonKey: anonKey);
  final suffix = DateTime.now().toUtc().microsecondsSinceEpoch;
  final emailA = 'crpro.rls.a.$suffix@example.com';
  final emailB = 'crpro.rls.b.$suffix@example.com';
  final password = 'Crpro9!${_randomToken(18)}';

  stdout.writeln('Matriz RLS CRpro');
  stdout.writeln('Proyecto: $baseUrl');
  stdout.writeln('Usuarios de prueba:');
  stdout.writeln('  A: $emailA');
  stdout.writeln('  B: $emailB');
  stdout.writeln('');

  final checks = <_Check>[];

  final authA = await _signUp(api, emailA, password, 'RLS A');
  final authB = await _signUp(api, emailB, password, 'RLS B');
  if (authA == null || authB == null) {
    stderr.writeln('No se pudieron crear las cuentas de prueba.');
    exit(1);
  }

  final idA = authA.userId;
  final idB = authB.userId;
  final tokenA = authA.accessToken;
  final tokenB = authB.accessToken;

  checks.add(
    _Check(
      'Trigger crea perfil para A',
      (await api.get('/rest/v1/users?select=id&id=eq.$idA', tokenA)).status ==
          200,
      'GET users?id=A',
    ),
  );

  final ownProfile = await api.get(
    '/rest/v1/users?select=id,email,role,is_active',
    tokenA,
  );
  final ownRows = _rows(ownProfile);
  checks.add(
    _Check(
      'A solo ve su propio perfil',
      ownProfile.status == 200 &&
          ownRows.length == 1 &&
          ownRows.single['id'] == idA,
      'filas=${ownRows.length}',
    ),
  );

  final bProfile = await api.get('/rest/v1/users?select=id&id=eq.$idB', tokenA);
  checks.add(
    _Check(
      'A no ve el perfil de B',
      bProfile.status == 200 && _rows(bProfile).isEmpty,
      'HTTP ${bProfile.status}, filas=${_rows(bProfile).length}',
    ),
  );

  final updateB = await api.patch('/rest/v1/users?id=eq.$idB', tokenA, {
    'display_name': 'hacked',
  });
  final updateBRows = _rows(updateB);
  checks.add(
    _Check(
      'A no edita el perfil de B',
      updateB.status >= 400 || updateBRows.isEmpty,
      'HTTP ${updateB.status}, filas=${updateBRows.length}',
    ),
  );

  final escalate = await api.patch('/rest/v1/users?id=eq.$idA', tokenA, {
    'role': 'admin',
  });
  checks.add(
    _Check(
      'A no puede cambiarse el rol',
      escalate.status >= 400,
      'HTTP ${escalate.status}',
    ),
  );

  final baseExercise = await api.get(
    '/rest/v1/exercises?select=id&created_by=is.null&limit=1',
    tokenA,
  );
  final baseRows = _rows(baseExercise);
  if (baseRows.isEmpty) {
    stderr.writeln('No hay ejercicios base visibles para A.');
    exit(1);
  }
  final baseExerciseId = baseRows.single['id'] as String;

  final customName = 'RLS test $suffix';
  final insertCustom = await api.post('/rest/v1/exercises', tokenA, {
    'created_by': idA,
    'name': customName,
    'muscle_group': 'chest',
    'is_custom': true,
    'is_active': true,
  }, preferReturn: true);
  final customRows = _rows(insertCustom);
  checks.add(
    _Check(
      'A crea un ejercicio personalizado',
      insertCustom.status == 201 && customRows.length == 1,
      'HTTP ${insertCustom.status}: ${insertCustom.body}',
    ),
  );
  final customId = customRows.isEmpty
      ? null
      : customRows.single['id'] as String;

  final insertGlobal = await api.post('/rest/v1/exercises', tokenA, {
    'name': 'Global hack $suffix',
    'muscle_group': 'chest',
    'is_custom': false,
  }, preferReturn: true);
  checks.add(
    _Check(
      'A no crea ejercicios globales',
      insertGlobal.status >= 400,
      'HTTP ${insertGlobal.status}',
    ),
  );

  if (customId != null) {
    final bReadCustom = await api.get(
      '/rest/v1/exercises?select=id&id=eq.$customId',
      tokenB,
    );
    checks.add(
      _Check(
        'B no ve el ejercicio personalizado de A',
        bReadCustom.status == 200 && _rows(bReadCustom).isEmpty,
        'filas=${_rows(bReadCustom).length}',
      ),
    );

    final bUpdateCustom = await api.patch(
      '/rest/v1/exercises?id=eq.$customId',
      tokenB,
      {'name': 'hacked'},
    );
    checks.add(
      _Check(
        'B no edita el ejercicio de A',
        bUpdateCustom.status >= 400 || _rows(bUpdateCustom).isEmpty,
        'HTTP ${bUpdateCustom.status}',
      ),
    );

    final bDeleteCustom = await api.delete(
      '/rest/v1/exercises?id=eq.$customId',
      tokenB,
    );
    final afterBDelete = await api.get(
      '/rest/v1/exercises?select=id&id=eq.$customId',
      tokenA,
    );
    checks.add(
      _Check(
        'B no borra el ejercicio de A',
        _rows(afterBDelete).length == 1,
        'HTTP delete ${bDeleteCustom.status}',
      ),
    );
  }

  final saveTemplate = await api.post(
    '/rest/v1/rpc/save_routine_template',
    tokenA,
    {
      'p_template_id': null,
      'p_title': 'RLS routine $suffix',
      'p_exercises': [
        {
          'exercise_id': baseExerciseId,
          'sets': [
            {
              'target_weight_kg': 20,
              'target_reps': 5,
              'target_rir': 2,
              'rest_seconds': 90,
            },
          ],
        },
      ],
    },
  );
  final templateId = saveTemplate.json is String
      ? saveTemplate.json as String
      : null;
  checks.add(
    _Check(
      'A guarda una plantilla por RPC',
      saveTemplate.status == 200 && templateId != null,
      'HTTP ${saveTemplate.status}',
    ),
  );

  if (templateId != null) {
    final aReadTemplate = await api.get(
      '/rest/v1/routine_templates?select=id&id=eq.$templateId',
      tokenA,
    );
    final bReadTemplate = await api.get(
      '/rest/v1/routine_templates?select=id&id=eq.$templateId',
      tokenB,
    );
    checks.add(
      _Check(
        'A ve su plantilla',
        _rows(aReadTemplate).length == 1,
        'filas=${_rows(aReadTemplate).length}',
      ),
    );
    checks.add(
      _Check(
        'B no ve la plantilla de A',
        bReadTemplate.status == 200 && _rows(bReadTemplate).isEmpty,
        'filas=${_rows(bReadTemplate).length}',
      ),
    );

    final bUpdateTemplate = await api.patch(
      '/rest/v1/routine_templates?id=eq.$templateId',
      tokenB,
      {'title': 'hacked'},
    );
    checks.add(
      _Check(
        'B no edita la plantilla de A',
        bUpdateTemplate.status >= 400 || _rows(bUpdateTemplate).isEmpty,
        'HTTP ${bUpdateTemplate.status}',
      ),
    );

    final bDeleteTemplate = await api.delete(
      '/rest/v1/routine_templates?id=eq.$templateId',
      tokenB,
    );
    final afterTemplateDelete = await api.get(
      '/rest/v1/routine_templates?select=id&id=eq.$templateId',
      tokenA,
    );
    checks.add(
      _Check(
        'B no borra la plantilla de A',
        _rows(afterTemplateDelete).length == 1,
        'HTTP delete ${bDeleteTemplate.status}',
      ),
    );

    await api.delete('/rest/v1/routine_templates?id=eq.$templateId', tokenA);
  }

  final clientSessionId = _uuidV4();
  final end = DateTime.now().toUtc();
  final start = end.subtract(const Duration(minutes: 10));
  final finishBody = {
    'p_client_session_id': clientSessionId,
    'p_session_title': 'RLS session $suffix',
    'p_routine_id': null,
    'p_start_time': start.toIso8601String(),
    'p_end_time': end.toIso8601String(),
    'p_duration_seconds': 600,
    'p_logs': [
      {
        'exercise_id': baseExerciseId,
        'set_number': 1,
        'weight_kg': 20,
        'reps_completed': 5,
        'rir_actual': 2,
        'rest_seconds_taken': 90,
      },
    ],
    'p_update_template': false,
    'p_save_as_template': false,
  };
  final finish = await api.post(
    '/rest/v1/rpc/finish_workout_session',
    tokenA,
    finishBody,
  );
  final finishRows = _rows(finish);
  final sessionId = finishRows.isEmpty
      ? null
      : finishRows.single['session_id'] as String?;
  checks.add(
    _Check(
      'A cierra una sesión por RPC',
      finish.status == 200 && sessionId != null,
      'HTTP ${finish.status}',
    ),
  );

  if (sessionId != null) {
    final aSessions = await api.get(
      '/rest/v1/workout_sessions?select=id,user_id',
      tokenA,
    );
    final bSessions = await api.get(
      '/rest/v1/workout_sessions?select=id',
      tokenB,
    );
    final bLogs = await api.get('/rest/v1/workout_logs?select=id', tokenB);
    checks.add(
      _Check(
        'A ve su sesión',
        _rows(aSessions).any((row) => row['id'] == sessionId),
        'filas=${_rows(aSessions).length}',
      ),
    );
    checks.add(
      _Check(
        'B no ve las sesiones de A',
        bSessions.status == 200 && _rows(bSessions).isEmpty,
        'filas=${_rows(bSessions).length}',
      ),
    );
    checks.add(
      _Check(
        'B no ve los logs de A',
        bLogs.status == 200 && _rows(bLogs).isEmpty,
        'filas=${_rows(bLogs).length}',
      ),
    );

    final ghostA = await api.post(
      '/rest/v1/rpc/get_last_exercise_logs',
      tokenA,
      {'p_exercise_id': baseExerciseId, 'p_user_id': null},
    );
    checks.add(
      _Check(
        'A obtiene su dato fantasma',
        ghostA.status == 200 && _rows(ghostA).length == 1,
        'HTTP ${ghostA.status}, filas=${_rows(ghostA).length}',
      ),
    );

    final ghostB = await api.post(
      '/rest/v1/rpc/get_last_exercise_logs',
      tokenB,
      {'p_exercise_id': baseExerciseId, 'p_user_id': idA},
    );
    checks.add(
      _Check(
        'B no consulta el fantasma de A',
        ghostB.status >= 400 && _rows(ghostB).isEmpty,
        'HTTP ${ghostB.status}',
      ),
    );

    final insertSession = await api.post('/rest/v1/workout_sessions', tokenA, {
      'client_session_id': _uuidV4(),
      'user_id': idA,
      'session_title': 'Direct insert $suffix',
      'start_time': start.toIso8601String(),
      'end_time': end.toIso8601String(),
      'duration_seconds': 600,
    }, preferReturn: true);
    checks.add(
      _Check(
        'La sesión solo se escribe por RPC',
        insertSession.status >= 400,
        'HTTP ${insertSession.status}',
      ),
    );

    final idempotent = await api.post(
      '/rest/v1/rpc/finish_workout_session',
      tokenA,
      finishBody,
    );
    final idempotentRows = _rows(idempotent);
    checks.add(
      _Check(
        'El cierre es idempotente',
        idempotent.status == 200 &&
            idempotentRows.length == 1 &&
            idempotentRows.single['session_id'] == sessionId,
        'HTTP ${idempotent.status}',
      ),
    );

    final deleteSession = await api.delete(
      '/rest/v1/workout_sessions?id=eq.$sessionId',
      tokenA,
    );
    checks.add(
      _Check(
        'El historial no se borra desde el cliente',
        deleteSession.status >= 400,
        'HTTP ${deleteSession.status}',
      ),
    );
  }

  if (customId != null) {
    await api.delete('/rest/v1/exercises?id=eq.$customId', tokenA);
  }

  final failures = checks.where((check) => !check.ok).length;
  for (final check in checks) {
    final mark = check.ok ? 'OK  ' : 'FAIL';
    stdout.writeln('$mark ${check.name} (${check.detail})');
  }
  stdout.writeln('');
  stdout.writeln(
    '${checks.length - failures}/${checks.length} comprobaciones OK',
  );
  stdout.writeln('Borra estas cuentas en Authentication > Users:');
  stdout.writeln('  $emailA');
  stdout.writeln('  $emailB');
  if (failures > 0) {
    exitCode = 1;
  }
}

Future<_AuthUser?> _signUp(
  _Api api,
  String email,
  String password,
  String displayName,
) async {
  final response = await api.post('/auth/v1/signup', null, {
    'email': email,
    'password': password,
    'data': {'display_name': displayName},
  }, authAsAnon: true);
  if (response.status != 200) {
    stderr.writeln('Signup falló: HTTP ${response.status} ${response.body}');
    return null;
  }
  final body = response.json as Map<String, dynamic>?;
  if (body == null) {
    stderr.writeln('Signup sin cuerpo JSON');
    return null;
  }
  final session = body['session'] as Map<String, dynamic>? ?? body;
  final accessToken = session['access_token'] as String?;
  final user = body['user'] as Map<String, dynamic>?;
  final userId = user?['id'] as String?;
  if (accessToken == null || userId == null) {
    stderr.writeln(
      'Signup sin sesión. ¿La confirmación de correo está activada?',
    );
    return null;
  }
  return _AuthUser(accessToken: accessToken, userId: userId);
}

List<Map<String, dynamic>> _rows(_Response response) {
  final json = response.json;
  if (json is List) {
    return json.whereType<Map<String, dynamic>>().toList();
  }
  return const [];
}

String _randomToken(int bytes) {
  final values = List<int>.generate(bytes, (_) => _random.nextInt(256));
  return base64Url.encode(values).replaceAll('=', '');
}

String _uuidV4() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((value) => value.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class _Api {
  _Api({required this.baseUrl, required this.anonKey});

  final String baseUrl;
  final String anonKey;
  final HttpClient _client = HttpClient();

  Future<_Response> get(String path, String token) => _send('GET', path, token);

  Future<_Response> post(
    String path,
    String? token,
    Object? body, {
    bool preferReturn = false,
    bool authAsAnon = false,
  }) => _send(
    'POST',
    path,
    authAsAnon ? anonKey : token,
    body: body,
    preferReturn: preferReturn,
  );

  Future<_Response> patch(String path, String token, Object? body) =>
      _send('PATCH', path, token, body: body, preferReturn: true);

  Future<_Response> delete(String path, String token) =>
      _send('DELETE', path, token);

  Future<_Response> _send(
    String method,
    String path,
    String? token, {
    Object? body,
    bool preferReturn = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final request = await _client.openUrl(method, uri);
    request.headers.set('apikey', anonKey);
    if (token != null) {
      request.headers.set('authorization', 'Bearer $token');
    }
    if (preferReturn) {
      request.headers.set('prefer', 'return=representation');
    }
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    Object? json;
    if (text.isNotEmpty) {
      try {
        json = jsonDecode(text);
      } on FormatException {
        json = null;
      }
    }
    return _Response(
      status: response.statusCode,
      json: json,
      body: text.length > 300 ? '${text.substring(0, 300)}…' : text,
    );
  }
}

class _Response {
  const _Response({
    required this.status,
    required this.json,
    required this.body,
  });

  final int status;
  final Object? json;
  final String body;
}

class _AuthUser {
  const _AuthUser({required this.accessToken, required this.userId});

  final String accessToken;
  final String userId;
}

class _Check {
  const _Check(this.name, this.ok, this.detail);

  final String name;
  final bool ok;
  final String detail;
}

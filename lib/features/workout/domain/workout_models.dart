class GhostSet {
  const GhostSet({
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    this.rir,
  });

  final int setNumber;
  final double weightKg;
  final int reps;
  final int? rir;

  Map<String, dynamic> toMap() => {
    'setNumber': setNumber,
    'weightKg': weightKg,
    'reps': reps,
    'rir': rir,
  };

  factory GhostSet.fromMap(Map<String, dynamic> map) => GhostSet(
    setNumber: (map['setNumber'] as num?)?.toInt() ?? 0,
    weightKg: (map['weightKg'] as num?)?.toDouble() ?? 0,
    reps: (map['reps'] as num?)?.toInt() ?? 0,
    rir: (map['rir'] as num?)?.toInt(),
  );
}

class ActiveSet {
  const ActiveSet({
    required this.setNumber,
    this.clientSetId,
    this.weightKg,
    this.reps,
    this.rir,
    this.restSeconds = 90,
    this.completed = false,
    this.completedAtMs,
    this.restEndsAtMs,
  });

  static const Object _unset = Object();

  final int setNumber;

  /// Stable identity for the UI (row keys, swipe animation).
  ///
  /// Local only: it is persisted in the active-session snapshot but never sent
  /// to the backend.
  final String? clientSetId;
  final double? weightKg;
  final int? reps;
  final int? rir;
  final int restSeconds;
  final bool completed;
  final int? completedAtMs;
  final int? restEndsAtMs;

  ActiveSet copyWith({
    int? setNumber,
    String? clientSetId,
    Object? weightKg = _unset,
    Object? reps = _unset,
    Object? rir = _unset,
    int? restSeconds,
    bool? completed,
    Object? completedAtMs = _unset,
    Object? restEndsAtMs = _unset,
  }) {
    return ActiveSet(
      setNumber: setNumber ?? this.setNumber,
      clientSetId: clientSetId ?? this.clientSetId,
      weightKg: identical(weightKg, _unset)
          ? this.weightKg
          : (weightKg as num?)?.toDouble(),
      reps: identical(reps, _unset) ? this.reps : (reps as num?)?.toInt(),
      rir: identical(rir, _unset) ? this.rir : (rir as num?)?.toInt(),
      restSeconds: restSeconds ?? this.restSeconds,
      completed: completed ?? this.completed,
      completedAtMs: identical(completedAtMs, _unset)
          ? this.completedAtMs
          : (completedAtMs as num?)?.toInt(),
      restEndsAtMs: identical(restEndsAtMs, _unset)
          ? this.restEndsAtMs
          : (restEndsAtMs as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap() => {
    'setNumber': setNumber,
    'clientSetId': clientSetId,
    'weightKg': weightKg,
    'reps': reps,
    'rir': rir,
    'restSeconds': restSeconds,
    'completed': completed,
    'completedAtMs': completedAtMs,
    'restEndsAtMs': restEndsAtMs,
  };

  factory ActiveSet.fromMap(Map<String, dynamic> map) => ActiveSet(
    setNumber: (map['setNumber'] as num?)?.toInt() ?? 1,
    clientSetId: map['clientSetId'] as String?,
    weightKg: (map['weightKg'] as num?)?.toDouble(),
    reps: (map['reps'] as num?)?.toInt(),
    rir: (map['rir'] as num?)?.toInt(),
    restSeconds: (map['restSeconds'] as num?)?.toInt() ?? 90,
    completed: map['completed'] as bool? ?? false,
    completedAtMs: (map['completedAtMs'] as num?)?.toInt(),
    restEndsAtMs: (map['restEndsAtMs'] as num?)?.toInt(),
  );
}

class ActiveExercise {
  const ActiveExercise({
    required this.exerciseId,
    required this.name,
    required this.sortOrder,
    required this.sets,
  });

  final String exerciseId;
  final String name;
  final int sortOrder;
  final List<ActiveSet> sets;

  ActiveExercise copyWith({
    String? exerciseId,
    String? name,
    int? sortOrder,
    List<ActiveSet>? sets,
  }) {
    return ActiveExercise(
      exerciseId: exerciseId ?? this.exerciseId,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
      sets: sets ?? this.sets,
    );
  }

  Map<String, dynamic> toMap() => {
    'exerciseId': exerciseId,
    'name': name,
    'sortOrder': sortOrder,
    'sets': sets.map((set) => set.toMap()).toList(),
  };

  factory ActiveExercise.fromMap(Map<String, dynamic> map) {
    final rawSets = map['sets'];
    final sets = <ActiveSet>[];
    if (rawSets is List) {
      for (final raw in rawSets) {
        sets.add(ActiveSet.fromMap(Map<String, dynamic>.from(raw as Map)));
      }
    }
    sets.sort((a, b) => a.setNumber.compareTo(b.setNumber));

    return ActiveExercise(
      exerciseId: map['exerciseId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      sets: sets,
    );
  }
}

class ActiveSession {
  const ActiveSession({
    required this.clientSessionId,
    required this.title,
    this.routineId,
    this.userId,
    required this.startedAtMs,
    this.updatedAtMs,
    required this.exercises,
  });

  static const int schemaVersion = 2;

  final String clientSessionId;
  final String title;
  final String? routineId;

  /// Owner of the workout, used to avoid resuming it for another account.
  final String? userId;
  final int startedAtMs;

  /// Last local write. Used to reconcile the UI with writes made by the
  /// notification action isolate.
  final int? updatedAtMs;
  final List<ActiveExercise> exercises;

  ActiveSession copyWith({
    String? title,
    String? userId,
    int? updatedAtMs,
    List<ActiveExercise>? exercises,
  }) {
    return ActiveSession(
      clientSessionId: clientSessionId,
      title: title ?? this.title,
      routineId: routineId,
      userId: userId ?? this.userId,
      startedAtMs: startedAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      exercises: exercises ?? this.exercises,
    );
  }

  int elapsedSecondsAt(int nowMs) =>
      ((nowMs - startedAtMs) / 1000).floor().clamp(0, 1 << 31);

  Map<String, dynamic> toMap() => {
    'schemaVersion': schemaVersion,
    'clientSessionId': clientSessionId,
    'title': title,
    'routineId': routineId,
    'userId': userId,
    'startedAtMs': startedAtMs,
    'updatedAtMs': updatedAtMs,
    'exercises': exercises.map((exercise) => exercise.toMap()).toList(),
  };

  factory ActiveSession.fromMap(Map<String, dynamic> map) {
    final rawExercises = map['exercises'];
    final exercises = <ActiveExercise>[];
    if (rawExercises is List) {
      for (final raw in rawExercises) {
        exercises.add(
          ActiveExercise.fromMap(Map<String, dynamic>.from(raw as Map)),
        );
      }
    }
    exercises.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return ActiveSession(
      clientSessionId: map['clientSessionId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      routineId: map['routineId'] as String?,
      userId: map['userId'] as String?,
      startedAtMs: (map['startedAtMs'] as num?)?.toInt() ?? 0,
      updatedAtMs: (map['updatedAtMs'] as num?)?.toInt(),
      exercises: exercises,
    );
  }
}

class CoachClient {
  const CoachClient({
    required this.clientId,
    required this.displayName,
    required this.email,
    this.lastWorkoutAt,
    required this.sessionCount,
  });

  final String clientId;
  final String displayName;
  final String email;
  final DateTime? lastWorkoutAt;
  final int sessionCount;

  factory CoachClient.fromMap(Map<String, dynamic> map) {
    final rawDate = map['last_workout_at'];
    return CoachClient(
      clientId: map['client_id'] as String,
      displayName: map['display_name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      lastWorkoutAt: rawDate is String ? DateTime.tryParse(rawDate) : null,
      sessionCount: (map['session_count'] as num?)?.toInt() ?? 0,
    );
  }
}

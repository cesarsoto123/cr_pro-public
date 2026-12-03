import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workout_notification_coordinator.dart';

final workoutNotificationCoordinatorProvider = Provider<void>((ref) {
  final coordinator = WorkoutNotificationCoordinator(ref);
  coordinator.start();
  ref.onDispose(coordinator.dispose);
});

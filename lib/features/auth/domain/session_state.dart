import 'user_profile.dart';
import 'user_role.dart';

enum SessionStatus { unknown, unauthenticated, authenticated }

class SessionState {
  const SessionState({
    required this.status,
    this.profile,
    this.message,
    this.explicitSignOut = false,
  });

  const SessionState.unknown() : this(status: SessionStatus.unknown);

  const SessionState.unauthenticated({
    String? message,
    bool explicitSignOut = false,
  }) : this(
         status: SessionStatus.unauthenticated,
         message: message,
         explicitSignOut: explicitSignOut,
       );

  const SessionState.authenticated(UserProfile profile)
    : this(status: SessionStatus.authenticated, profile: profile);

  final SessionStatus status;
  final UserProfile? profile;
  final String? message;

  /// True only for a user-initiated sign out, so transient session losses can
  /// preserve the active workout and its notifications.
  final bool explicitSignOut;

  bool get isAuthenticated => status == SessionStatus.authenticated;

  UserRole? get role => profile?.role;
}

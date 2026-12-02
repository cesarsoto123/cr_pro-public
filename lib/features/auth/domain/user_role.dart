enum UserRole {
  client,
  coach,
  admin;

  static UserRole fromDb(String value) => switch (value) {
    'admin' => UserRole.admin,
    'coach' => UserRole.coach,
    _ => UserRole.client,
  };

  String get dbValue => name;

  String get label => switch (this) {
    UserRole.client => 'Cliente',
    UserRole.coach => 'Coach',
    UserRole.admin => 'Administrador',
  };
}

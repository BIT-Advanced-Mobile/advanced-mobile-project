/// Valeurs identiques à celles du backend.
enum UserRole {
  student('Étudiant'),
  staff('Personnel'),
  admin('Administrateur');

  const UserRole(this.label);
  final String label;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.isActive = true,
  });

  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final bool isActive;

  AppUser copyWith({UserRole? role, bool? isActive}) => AppUser(
    id: id,
    fullName: fullName,
    email: email,
    role: role ?? this.role,
    isActive: isActive ?? this.isActive,
  );
}

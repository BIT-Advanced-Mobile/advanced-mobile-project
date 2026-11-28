import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/app_user.dart';

/// Compte de démonstration : il ne peut pas se modifier lui-même.
const currentAdminId = 'user-admin';

class UsersState {
  const UsersState({required this.users, this.query = ''});
  final List<AppUser> users;
  final String query;

  List<AppUser> get visible {
    final q = query.trim().toLowerCase();
    return users
        .where(
          (u) =>
              u.fullName.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q),
        )
        .toList();
  }
}

/// Données fictives, à remplacer par les routes /api/admin/users.
class UsersCubit extends Cubit<UsersState> {
  UsersCubit()
    : super(
        const UsersState(
          users: [
            AppUser(
              id: currentAdminId,
              fullName: 'Admin Démo',
              email: 'admin@campuseats.test',
              role: UserRole.admin,
            ),
            AppUser(
              id: 'user-staff',
              fullName: 'Personnel Démo',
              email: 'staff@campuseats.test',
              role: UserRole.staff,
            ),
            AppUser(
              id: 'user-student',
              fullName: 'Étudiant Démo',
              email: 'etudiant@campuseats.test',
              role: UserRole.student,
            ),
          ],
        ),
      );

  void search(String q) => emit(UsersState(users: state.users, query: q));

  void setRole(String id, UserRole role) =>
      _update(id, (u) => u.copyWith(role: role));

  void setActive(String id, bool active) =>
      _update(id, (u) => u.copyWith(isActive: active));

  void _update(String id, AppUser Function(AppUser) change) {
    if (id == currentAdminId) return;
    emit(
      UsersState(
        users: [for (final u in state.users) u.id == id ? change(u) : u],
        query: state.query,
      ),
    );
  }
}

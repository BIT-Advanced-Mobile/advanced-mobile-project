import 'package:flutter_bloc/flutter_bloc.dart';

enum Role { staff, admin }

class AuthState {
  const AuthState({this.role, this.error});
  final Role? role; // null = non connecté
  final String? error;
}

/// Connexion FICTIVE pour la démonstration.
/// À remplacer par POST /api/auth/login ; le rôle viendra du serveur.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(const AuthState());

  void login(String email, String password) {
    final role = switch (email.trim().toLowerCase()) {
      'staff@campuseats.test' => Role.staff,
      'admin@campuseats.test' => Role.admin,
      _ => null,
    };
    if (role == null || password != 'demo123') {
      emit(const AuthState(error: 'Identifiants incorrects'));
    } else {
      emit(AuthState(role: role));
    }
  }

  void logout() => emit(const AuthState());
}

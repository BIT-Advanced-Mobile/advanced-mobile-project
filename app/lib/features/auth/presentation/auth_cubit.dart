import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/auth_repository.dart';
import '../domain/auth_user.dart';

enum AuthStatus { loading, signedOut, signedIn, failure }

class AuthState extends Equatable {
  const AuthState({this.status = AuthStatus.loading, this.user, this.error});

  final AuthStatus status;
  final AuthUser? user;
  final String? error;

  @override
  List<Object?> get props => [status, user, error];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState());
  final AuthRepository _repository;

  Future<void> restore() async {
    try {
      final user = await _repository.restoreSession();
      emit(
        AuthState(
          status: user == null ? AuthStatus.signedOut : AuthStatus.signedIn,
          user: user,
        ),
      );
    } catch (error) {
      emit(
        AuthState(status: AuthStatus.signedOut, error: authErrorMessage(error)),
      );
    }
  }

  Future<void> signIn(String email, String password) =>
      _authenticate(() => _repository.signIn(email, password));

  Future<void> register(String name, String email, String password) =>
      _authenticate(() => _repository.register(name, email, password));

  Future<void> _authenticate(Future<AuthUser> Function() action) async {
    emit(const AuthState(status: AuthStatus.loading));
    try {
      final user = await action();
      emit(AuthState(status: AuthStatus.signedIn, user: user));
    } catch (error) {
      emit(
        AuthState(status: AuthStatus.failure, error: authErrorMessage(error)),
      );
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    emit(const AuthState(status: AuthStatus.signedOut));
  }
}

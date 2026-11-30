import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/users_repository.dart';
import '../domain/app_user.dart';

class UsersState {
  const UsersState({
    this.users = const [],
    this.query = '',
    this.currentAdminId = '',
    this.loading = false,
    this.error,
  });

  final List<AppUser> users;
  final String query;
  final String currentAdminId;
  final bool loading;
  final String? error;

  List<AppUser> get visible {
    final q = query.trim().toLowerCase();
    return users
        .where(
          (user) =>
              user.fullName.toLowerCase().contains(q) ||
              user.email.toLowerCase().contains(q),
        )
        .toList();
  }
}

class UsersCubit extends Cubit<UsersState> {
  UsersCubit(this._repository, this._currentAdminId)
    : super(UsersState(currentAdminId: _currentAdminId));

  final UsersRepository _repository;
  final String _currentAdminId;

  Future<void> load() async {
    emit(
      UsersState(
        users: state.users,
        query: state.query,
        currentAdminId: _currentAdminId,
        loading: true,
      ),
    );
    try {
      final users = await _repository.getUsers();
      emit(
        UsersState(
          users: users,
          query: state.query,
          currentAdminId: _currentAdminId,
        ),
      );
    } catch (error) {
      emit(
        UsersState(
          users: state.users,
          query: state.query,
          currentAdminId: _currentAdminId,
          error: error.toString(),
        ),
      );
    }
  }

  void search(String query) => emit(
    UsersState(
      users: state.users,
      query: query,
      currentAdminId: _currentAdminId,
    ),
  );

  Future<void> setRole(String id, UserRole role) async {
    if (id == _currentAdminId) return;
    try {
      await _repository.setRole(id, role);
      await load();
    } catch (error) {
      emit(
        UsersState(
          users: state.users,
          query: state.query,
          currentAdminId: _currentAdminId,
          error: error.toString(),
        ),
      );
    }
  }

  Future<void> setActive(String id, bool active) async {
    if (id == _currentAdminId) return;
    try {
      await _repository.setActive(id, active);
      await load();
    } catch (error) {
      emit(
        UsersState(
          users: state.users,
          query: state.query,
          currentAdminId: _currentAdminId,
          error: error.toString(),
        ),
      );
    }
  }
}

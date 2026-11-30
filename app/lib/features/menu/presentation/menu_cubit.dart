import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/menu_repository.dart';
import '../domain/dish.dart';

enum MenuStatus { initial, loading, loaded, failure }

class MenuState extends Equatable {
  const MenuState({
    this.status = MenuStatus.initial,
    this.dishes = const [],
    this.error,
  });

  final MenuStatus status;
  final List<Dish> dishes;
  final String? error;

  @override
  List<Object?> get props => [status, dishes, error];
}

class MenuCubit extends Cubit<MenuState> {
  MenuCubit(this._repository) : super(const MenuState());
  final MenuRepository _repository;

  Future<void> load() async {
    emit(const MenuState(status: MenuStatus.loading));
    try {
      final cached = await _repository.getCachedMenu();
      if (cached.isNotEmpty) {
        emit(MenuState(status: MenuStatus.loaded, dishes: cached));
      }
      final fresh = await _repository.refreshMenu();
      emit(MenuState(status: MenuStatus.loaded, dishes: fresh));
    } catch (error) {
      emit(
        MenuState(
          status: state.dishes.isNotEmpty
              ? MenuStatus.loaded
              : MenuStatus.failure,
          dishes: state.dishes,
          error: menuErrorMessage(error),
        ),
      );
    }
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../catalog/domain/menu.dart';
import '../../domain/planning_repository.dart';
import '../../../time_slots/domain/time_slot.dart';

class PlanningState {
  const PlanningState({
    this.menus = const [],
    this.slots = const [],
    this.error,
  });
  final List<Menu> menus;
  final List<TimeSlot> slots;
  final String? error;
}

class PlanningCubit extends Cubit<PlanningState> {
  PlanningCubit(this._repo) : super(const PlanningState());
  final PlanningRepository _repo;

  Future<void> load() => _run(() async {});
  Future<void> saveMenu(Menu m) => _run(() => _repo.saveMenu(m));
  Future<void> deleteMenu(String id) => _run(() => _repo.deleteMenu(id));
  Future<void> saveSlot(TimeSlot s) => _run(() => _repo.saveTimeSlot(s));

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      emit(
        PlanningState(
          menus: await _repo.getMenus(),
          slots: await _repo.getTimeSlots(),
        ),
      );
    } catch (_) {
      emit(
        PlanningState(
          menus: state.menus,
          slots: state.slots,
          error: 'L\'opération a échoué',
        ),
      );
    }
  }
}

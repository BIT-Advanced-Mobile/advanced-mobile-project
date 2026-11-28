import '../../catalog/domain/menu.dart';
import '../domain/planning_repository.dart';
import '../../time_slots/domain/time_slot.dart';

class FakePlanningRepository implements PlanningRepository {
  final List<Menu> _menus = [
    const Menu(
      id: 'menu-1',
      date: '2026-11-30',
      title: 'Menu du jour',
      dishIds: ['dish-1', 'dish-2'],
      isPublished: true,
    ),
  ];
  final List<TimeSlot> _slots = [
    const TimeSlot(
      id: 'slot-1',
      date: '2026-11-30',
      startTime: '12:00',
      endTime: '12:30',
      capacity: 30,
      booked: 12,
    ),
  ];
  int _nextId = 2;

  @override
  Future<List<Menu>> getMenus() async => List.of(_menus);

  @override
  Future<void> saveMenu(Menu menu) async {
    if (menu.id.isEmpty) {
      _menus.add(menu.copyWith(id: 'menu-${_nextId++}'));
    } else {
      _menus[_menus.indexWhere((m) => m.id == menu.id)] = menu;
    }
  }

  @override
  Future<void> deleteMenu(String id) async =>
      _menus.removeWhere((m) => m.id == id);

  @override
  Future<List<TimeSlot>> getTimeSlots() async => List.of(_slots);

  @override
  Future<void> saveTimeSlot(TimeSlot slot) async {
    if (slot.capacity < slot.booked) {
      throw StateError('Capacité inférieure aux réservations');
    }
    if (slot.id.isEmpty) {
      _slots.add(slot.copyWith(id: 'slot-${_nextId++}'));
    } else {
      _slots[_slots.indexWhere((s) => s.id == slot.id)] = slot;
    }
  }
}

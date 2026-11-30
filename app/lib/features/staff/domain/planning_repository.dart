import '../../catalog/domain/menu.dart';
import '../../time_slots/domain/time_slot.dart';

abstract class PlanningRepository {
  Future<List<Menu>> getMenus();
  Future<void> saveMenu(Menu menu);
  Future<void> deleteMenu(String id);
  Future<List<TimeSlot>> getTimeSlots();

  /// Pas de suppression : un créneau est seulement désactivé.
  Future<void> saveTimeSlot(TimeSlot slot);
}
